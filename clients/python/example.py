"""
Python client example for Helios Multi-Consensus RPC Server
All requests automatically go through 2/3 majority consensus validation
"""

from web3 import Web3
import requests
import json

# ============================================================================
# Example 1: Using web3.py (high-level)
# ============================================================================

def example_web3():
    print("=== web3.py Example ===\n")
    
    # Connect to Helios multi-consensus server
    w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))
    
    # Check connection
    if not w3.is_connected():
        print("Failed to connect to server")
        return
    
    print("✅ Connected to Helios multi-consensus server\n")
    
    # Get current block number (with 2/3 consensus)
    block_number = w3.eth.block_number
    print(f"Current block: {block_number}")
    
    # Get balance (with 2/3 consensus)
    address = '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb'
    balance_wei = w3.eth.get_balance(address)
    balance_eth = w3.from_wei(balance_wei, 'ether')
    print(f"Balance: {balance_wei} wei")
    print(f"Balance: {balance_eth} ETH")
    
    # Get transaction count (nonce)
    nonce = w3.eth.get_transaction_count(address)
    print(f"Nonce: {nonce}")
    
    # Get gas price
    gas_price = w3.eth.gas_price
    gas_price_gwei = w3.from_wei(gas_price, 'gwei')
    print(f"Gas price: {gas_price} wei")
    print(f"Gas price: {gas_price_gwei} gwei")
    
    # Get chain ID
    chain_id = w3.eth.chain_id
    print(f"Chain ID: {chain_id}")
    
    # Get latest block
    block = w3.eth.get_block('latest')
    print(f"Latest block hash: {block['hash'].hex()}")
    print(f"Block timestamp: {block['timestamp']}")
    print(f"Transaction count: {len(block['transactions'])}")
    
    # Get contract code
    contract_address = '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48'  # USDC
    code = w3.eth.get_code(contract_address)
    print(f"Contract code length: {len(code)} bytes")
    
    # Call contract (read-only)
    # Example: balanceOf(address)
    from web3 import Web3 as W3
    data = W3.keccak(text='balanceOf(address)')[:4].hex() + address[2:].zfill(64)
    result = w3.eth.call({
        'to': contract_address,
        'data': data
    })
    print(f"Contract call result: {result.hex()}")
    
    # Estimate gas
    gas_estimate = w3.eth.estimate_gas({
        'to': address,
        'value': w3.to_wei(0.1, 'ether')
    })
    print(f"Gas estimate: {gas_estimate}")
    
    # Get transaction receipt (if you have a tx hash)
    tx_hash = '0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef'
    try:
        receipt = w3.eth.get_transaction_receipt(tx_hash)
        print(f"Transaction status: {receipt['status']}")
        print(f"Gas used: {receipt['gasUsed']}")
    except Exception as e:
        print(f"Transaction not found (expected for example): {e}")


# ============================================================================
# Example 2: Using raw requests (no dependencies)
# ============================================================================

def example_raw_requests():
    print("\n=== Raw Requests Example ===\n")
    
    rpc_url = 'http://localhost:8545'
    
    def rpc_call(method, params=None):
        """Make a JSON-RPC call"""
        if params is None:
            params = []
        
        payload = {
            'jsonrpc': '2.0',
            'method': method,
            'params': params,
            'id': 1
        }
        
        response = requests.post(rpc_url, json=payload)
        data = response.json()
        
        if 'error' in data:
            raise Exception(data['error']['message'])
        
        return data['result']
    
    # Get block number
    block_number_hex = rpc_call('eth_blockNumber')
    block_number = int(block_number_hex, 16)
    print(f"Current block (hex): {block_number_hex}")
    print(f"Current block (dec): {block_number}")
    
    # Get balance
    balance_hex = rpc_call('eth_getBalance', [
        '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
        'latest'
    ])
    balance = int(balance_hex, 16)
    print(f"Balance (hex): {balance_hex}")
    print(f"Balance (wei): {balance}")
    print(f"Balance (ETH): {balance / 1e18}")
    
    # Get gas price
    gas_price_hex = rpc_call('eth_gasPrice')
    gas_price = int(gas_price_hex, 16)
    print(f"Gas price (hex): {gas_price_hex}")
    print(f"Gas price (wei): {gas_price}")
    print(f"Gas price (gwei): {gas_price / 1e9}")
    
    # Get chain ID
    chain_id_hex = rpc_call('eth_chainId')
    chain_id = int(chain_id_hex, 16)
    print(f"Chain ID (hex): {chain_id_hex}")
    print(f"Chain ID (dec): {chain_id}")
    
    # Get transaction count
    nonce_hex = rpc_call('eth_getTransactionCount', [
        '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
        'latest'
    ])
    nonce = int(nonce_hex, 16)
    print(f"Nonce (hex): {nonce_hex}")
    print(f"Nonce (dec): {nonce}")
    
    # Get block by number
    block = rpc_call('eth_getBlockByNumber', ['latest', False])
    print(f"Block hash: {block['hash']}")
    print(f"Block number: {block['number']}")
    print(f"Block timestamp: {int(block['timestamp'], 16)}")
    
    # Call contract
    call_result = rpc_call('eth_call', [
        {
            'to': '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48',
            'data': '0x70a08231000000000000000000000000742d35Cc6634C0532925a3b844Bc9e7595f0bEb'
        },
        'latest'
    ])
    print(f"Contract call result: {call_result}")
    
    # Estimate gas
    gas_estimate_hex = rpc_call('eth_estimateGas', [
        {
            'to': '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb',
            'value': '0x16345785d8a0000'  # 0.1 ETH in hex
        }
    ])
    gas_estimate = int(gas_estimate_hex, 16)
    print(f"Gas estimate (hex): {gas_estimate_hex}")
    print(f"Gas estimate (dec): {gas_estimate}")


# ============================================================================
# Example 3: Sending a transaction (requires private key)
# ============================================================================

def example_send_transaction():
    print("\n=== Send Transaction Example ===\n")
    
    w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))
    
    # NOTE: This is just an example structure
    # In production, use a real private key
    print("To send a transaction:")
    print("1. Create transaction dict with to, value, gas, etc.")
    print("2. Sign with your private key: signed = w3.eth.account.sign_transaction(tx, private_key)")
    print("3. Send: tx_hash = w3.eth.send_raw_transaction(signed.rawTransaction)")
    print("4. The transaction will be validated by 2/3 consensus nodes")
    print("5. Get receipt: receipt = w3.eth.wait_for_transaction_receipt(tx_hash)")
    
    # Example of getting suggested gas price
    gas_price = w3.eth.gas_price
    print(f"\nSuggested gas price: {gas_price} wei")
    print(f"Suggested gas price: {w3.from_wei(gas_price, 'gwei')} gwei")
    
    # Example of getting max priority fee (EIP-1559)
    try:
        max_priority_fee = w3.eth.max_priority_fee
        print(f"Max priority fee: {max_priority_fee} wei")
        print(f"Max priority fee: {w3.from_wei(max_priority_fee, 'gwei')} gwei")
    except Exception as e:
        print(f"Max priority fee not available: {e}")


# ============================================================================
# Example 4: Working with smart contracts
# ============================================================================

def example_smart_contract():
    print("\n=== Smart Contract Example ===\n")
    
    w3 = Web3(Web3.HTTPProvider('http://localhost:8545'))
    
    # USDC contract address
    usdc_address = '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48'
    
    # Minimal ERC20 ABI (just what we need)
    erc20_abi = [
        {
            'constant': True,
            'inputs': [{'name': '_owner', 'type': 'address'}],
            'name': 'balanceOf',
            'outputs': [{'name': 'balance', 'type': 'uint256'}],
            'type': 'function'
        },
        {
            'constant': True,
            'inputs': [],
            'name': 'decimals',
            'outputs': [{'name': '', 'type': 'uint8'}],
            'type': 'function'
        },
        {
            'constant': True,
            'inputs': [],
            'name': 'symbol',
            'outputs': [{'name': '', 'type': 'string'}],
            'type': 'function'
        }
    ]
    
    # Create contract instance
    contract = w3.eth.contract(address=usdc_address, abi=erc20_abi)
    
    # Call contract functions (all with 2/3 consensus!)
    address = '0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb'
    
    try:
        balance = contract.functions.balanceOf(address).call()
        decimals = contract.functions.decimals().call()
        symbol = contract.functions.symbol().call()
        
        print(f"Token: {symbol}")
        print(f"Decimals: {decimals}")
        print(f"Balance: {balance}")
        print(f"Balance (formatted): {balance / (10 ** decimals)} {symbol}")
    except Exception as e:
        print(f"Contract call failed (expected if mock): {e}")


# ============================================================================
# Main
# ============================================================================

def main():
    print("Helios Multi-Consensus Python Client Examples\n")
    print("All requests go through 2/3 majority consensus validation!\n")
    print("Make sure the server is running on http://localhost:8545\n")
    
    try:
        # Run examples
        example_web3()
        example_raw_requests()
        example_send_transaction()
        example_smart_contract()
        
        print("\n✅ All examples completed!")
        
    except Exception as e:
        print(f"\n❌ Error: {e}")
        print("\nMake sure the Helios multi-consensus server is running:")
        print("  dune exec server/main.exe")


if __name__ == '__main__':
    main()

