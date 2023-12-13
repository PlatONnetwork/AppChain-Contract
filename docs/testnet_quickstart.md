# Quick Start A Testnet Childchain

## QuickStart

1. Modify the '.env.testnet_quickstart_config' file in the project root directory to '.env'. 

2. Modify the values of each item in the '.env' file.

3. Modify the 'testnetQuickStartGenesisValidatorKeys.json.bak' file in the project root directory to 'xxx.json' (any name you want!!) and Modify the values of each item in the 'xxx.json' file.

4. Execute script：



**script**

./testnet_quickstart.sh ${creater_keystore_path} ${password_path} ${owner_keystore_path} ${password_path}

**example**

```sh 
# creater:  ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894      address: 0x4779472533Ed1B8Fe6d6E0d212F2aA02Ffd84b9F
# owner:    ./75a8f9b1-73cc-4d57-952d-673efe1efee2      address: 0x62953f9213f899f2A51680C2fBB4282a2591bfc8  
./testnet_quickstart.sh ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894 ./password  ./75a8f9b1-73cc-4d57-952d-673efe1efee2 ./password
```

## .env description

|param name|description|example|
|---|---|---|
|BLOCK_CHAIN_NET_RPC_URL|RCP URL of the target blockchain network|https://devnet2openapi.platon.network/rpc|
|REGISTRY_FACTORY|address of RegistryFactory|0x...|
|CHILDCHAIN_ID|chainId for childchain|12306|
|MIN_STAKE|min amount threshold for stake|1000|
|MIN_DELEGATE|min amount threshold for delegate|10|
|TOKEN|token address for childchain token|0x...|
|CHILD_STAKE_HANDLER|stakeHandler address of childchain|0x...|
|CHILD_DEPOSIT_HANDLER|depositHandler address of childchain|0x...|
|CHILD_WITHDRAW_MANAGER|withdrawManager address of childchain|0x...|
|ISSUANCE_OPTION|issuance option for childchain token|0: none; 1: only L1; 2: only L2; 3: both|
|GENESIS_VALIDATORS_KEY_JSON_FILE|JSON file for the key of Genesis validator for childchain (NOTE: for checkpoint manager and stake manager)|eg: testnetQuickStartGenesisValidatorKeys.json|
|STAKE_OWNER|the owner of genesis validator|0x...|
|STAKE_AMOUNT|the stake amount of genesis validator|1000000000|
|COMMISSION_RATE|The commission percentage that the validator can extract from the stake rewards (value range: 0~100)|eg: 10 mean 10%|



## JSON file for the key of Genesis validator

(Note: The content of `JSON file for the key of Genesis validator` is in the form of a JSON array.)

|param name|description|example|
|---|---|---|
|address|hex address of genesis validator|0x...|
|blsKey|hex bls public key of genesis validator|0x...|
|pubKey|hex ecds public key of genesis validator (NOTE: The pubKey is the public key that generates the address of genesis validator)|0x...|