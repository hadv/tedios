// Go client example for Helios Multi-Consensus RPC Server
// All requests automatically go through 2/3 majority consensus validation

package main

import (
	"context"
	"fmt"
	"log"
	"math/big"

	"github.com/ethereum/go-ethereum"
	"github.com/ethereum/go-ethereum/common"
	"github.com/ethereum/go-ethereum/ethclient"
	"github.com/ethereum/go-ethereum/rpc"
)

// Example 1: Using go-ethereum's ethclient (high-level)
func exampleEthClient() error {
	fmt.Println("=== go-ethereum ethclient Example ===\n")

	// Connect to Helios multi-consensus server
	client, err := ethclient.Dial("http://localhost:8545")
	if err != nil {
		return fmt.Errorf("failed to connect: %v", err)
	}
	defer client.Close()

	ctx := context.Background()

	// Get current block number (with 2/3 consensus)
	blockNumber, err := client.BlockNumber(ctx)
	if err != nil {
		return fmt.Errorf("failed to get block number: %v", err)
	}
	fmt.Printf("Current block: %d\n", blockNumber)

	// Get balance (with 2/3 consensus)
	address := common.HexToAddress("0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb")
	balance, err := client.BalanceAt(ctx, address, nil)
	if err != nil {
		return fmt.Errorf("failed to get balance: %v", err)
	}
	fmt.Printf("Balance: %s wei\n", balance.String())

	// Convert to ETH
	ethBalance := new(big.Float).Quo(
		new(big.Float).SetInt(balance),
		new(big.Float).SetInt(big.NewInt(1e18)),
	)
	fmt.Printf("Balance: %s ETH\n", ethBalance.String())

	// Get nonce (transaction count)
	nonce, err := client.NonceAt(ctx, address, nil)
	if err != nil {
		return fmt.Errorf("failed to get nonce: %v", err)
	}
	fmt.Printf("Nonce: %d\n", nonce)

	// Get gas price
	gasPrice, err := client.SuggestGasPrice(ctx)
	if err != nil {
		return fmt.Errorf("failed to get gas price: %v", err)
	}
	fmt.Printf("Gas price: %s wei\n", gasPrice.String())

	// Get chain ID
	chainID, err := client.ChainID(ctx)
	if err != nil {
		return fmt.Errorf("failed to get chain ID: %v", err)
	}
	fmt.Printf("Chain ID: %s\n", chainID.String())

	// Get block by number
	block, err := client.BlockByNumber(ctx, nil) // nil = latest
	if err != nil {
		return fmt.Errorf("failed to get block: %v", err)
	}
	fmt.Printf("Latest block hash: %s\n", block.Hash().Hex())
	fmt.Printf("Block number: %d\n", block.Number().Uint64())
	fmt.Printf("Block timestamp: %d\n", block.Time())
	fmt.Printf("Transaction count: %d\n", len(block.Transactions()))

	// Get contract code
	contractAddr := common.HexToAddress("0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48") // USDC
	code, err := client.CodeAt(ctx, contractAddr, nil)
	if err != nil {
		return fmt.Errorf("failed to get code: %v", err)
	}
	fmt.Printf("Contract code length: %d bytes\n", len(code))

	// Call contract (read-only)
	// Example: balanceOf(address)
	data := common.FromHex("0x70a08231000000000000000000000000742d35Cc6634C0532925a3b844Bc9e7595f0bEb")
	msg := ethereum.CallMsg{
		To:   &contractAddr,
		Data: data,
	}
	result, err := client.CallContract(ctx, msg, nil)
	if err != nil {
		return fmt.Errorf("failed to call contract: %v", err)
	}
	fmt.Printf("Contract call result: %x\n", result)

	// Estimate gas
	toAddr := common.HexToAddress("0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb")
	value := big.NewInt(1e17) // 0.1 ETH
	gasEstimate, err := client.EstimateGas(ctx, ethereum.CallMsg{
		To:    &toAddr,
		Value: value,
	})
	if err != nil {
		return fmt.Errorf("failed to estimate gas: %v", err)
	}
	fmt.Printf("Gas estimate: %d\n", gasEstimate)

	// Get transaction receipt (if you have a tx hash)
	txHash := common.HexToHash("0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef")
	receipt, err := client.TransactionReceipt(ctx, txHash)
	if err != nil {
		fmt.Printf("Transaction not found (expected for example): %v\n", err)
	} else {
		fmt.Printf("Transaction status: %d\n", receipt.Status)
		fmt.Printf("Gas used: %d\n", receipt.GasUsed)
	}

	return nil
}

// Example 2: Using raw RPC client (low-level)
func exampleRawRPC() error {
	fmt.Println("\n=== Raw RPC Client Example ===\n")

	// Connect to Helios multi-consensus server
	client, err := rpc.Dial("http://localhost:8545")
	if err != nil {
		return fmt.Errorf("failed to connect: %v", err)
	}
	defer client.Close()

	ctx := context.Background()

	// Get block number
	var blockNumber string
	err = client.CallContext(ctx, &blockNumber, "eth_blockNumber")
	if err != nil {
		return fmt.Errorf("failed to get block number: %v", err)
	}
	fmt.Printf("Current block (hex): %s\n", blockNumber)

	// Get balance
	var balance string
	err = client.CallContext(ctx, &balance, "eth_getBalance",
		"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb", "latest")
	if err != nil {
		return fmt.Errorf("failed to get balance: %v", err)
	}
	fmt.Printf("Balance (hex): %s\n", balance)

	// Get gas price
	var gasPrice string
	err = client.CallContext(ctx, &gasPrice, "eth_gasPrice")
	if err != nil {
		return fmt.Errorf("failed to get gas price: %v", err)
	}
	fmt.Printf("Gas price (hex): %s\n", gasPrice)

	// Get chain ID
	var chainID string
	err = client.CallContext(ctx, &chainID, "eth_chainId")
	if err != nil {
		return fmt.Errorf("failed to get chain ID: %v", err)
	}
	fmt.Printf("Chain ID (hex): %s\n", chainID)

	// Get transaction count
	var nonce string
	err = client.CallContext(ctx, &nonce, "eth_getTransactionCount",
		"0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb", "latest")
	if err != nil {
		return fmt.Errorf("failed to get nonce: %v", err)
	}
	fmt.Printf("Nonce (hex): %s\n", nonce)

	// Get block by number
	var block map[string]interface{}
	err = client.CallContext(ctx, &block, "eth_getBlockByNumber", "latest", false)
	if err != nil {
		return fmt.Errorf("failed to get block: %v", err)
	}
	fmt.Printf("Block hash: %v\n", block["hash"])
	fmt.Printf("Block number: %v\n", block["number"])

	// Call contract
	var callResult string
	err = client.CallContext(ctx, &callResult, "eth_call",
		map[string]interface{}{
			"to":   "0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48",
			"data": "0x70a08231000000000000000000000000742d35Cc6634C0532925a3b844Bc9e7595f0bEb",
		},
		"latest")
	if err != nil {
		return fmt.Errorf("failed to call contract: %v", err)
	}
	fmt.Printf("Contract call result: %s\n", callResult)

	return nil
}

// Example 3: Sending a transaction (requires private key)
func exampleSendTransaction() error {
	fmt.Println("\n=== Send Transaction Example ===\n")

	client, err := ethclient.Dial("http://localhost:8545")
	if err != nil {
		return fmt.Errorf("failed to connect: %v", err)
	}
	defer client.Close()

	ctx := context.Background()

	// NOTE: This is just an example structure
	// In production, use a real private key and sign the transaction
	fmt.Println("To send a transaction:")
	fmt.Println("1. Create and sign transaction with your private key")
	fmt.Println("2. Call client.SendTransaction(ctx, signedTx)")
	fmt.Println("3. The transaction will be validated by 2/3 consensus nodes")
	fmt.Println("4. Get receipt with client.TransactionReceipt(ctx, txHash)")

	// Example of getting suggested gas price for transaction
	gasPrice, err := client.SuggestGasPrice(ctx)
	if err != nil {
		return fmt.Errorf("failed to get gas price: %v", err)
	}
	fmt.Printf("\nSuggested gas price: %s wei\n", gasPrice.String())

	// Example of getting suggested gas tip cap (EIP-1559)
	gasTipCap, err := client.SuggestGasTipCap(ctx)
	if err != nil {
		fmt.Printf("Failed to get gas tip cap: %v\n", err)
	} else {
		fmt.Printf("Suggested gas tip cap: %s wei\n", gasTipCap.String())
	}

	return nil
}

func main() {
	fmt.Println("Helios Multi-Consensus Go Client Examples\n")
	fmt.Println("All requests go through 2/3 majority consensus validation!\n")
	fmt.Println("Make sure the server is running on http://localhost:8545\n")

	// Run examples
	if err := exampleEthClient(); err != nil {
		log.Printf("ethclient example error: %v", err)
	}

	if err := exampleRawRPC(); err != nil {
		log.Printf("raw RPC example error: %v", err)
	}

	if err := exampleSendTransaction(); err != nil {
		log.Printf("send transaction example error: %v", err)
	}

	fmt.Println("\n✅ All examples completed!")
}
