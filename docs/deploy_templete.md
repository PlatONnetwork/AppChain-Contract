# Deployment Templete Contracts

## Deployment

1. Modify the '.env.deploy_templete_config' file in the project root directory to '.env'.

2. Modify the values of each item in the '.env' file.

3. Execute script：



**script**

./deploy_templete.sh ${deployer_keystore_path} ${password_path}

**example**

```sh 
# deployer: ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894    address: 0x4779472533Ed1B8Fe6d6E0d212F2aA02Ffd84b9F
./deploy_templete.sh ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894 ./password 
```

## .env description

|param name|description|example|
|---|---|---|
|BLOCK_CHAIN_NET_RPC_URL|RCP URL of the target blockchain network|https://devnet2openapi.platon.network/rpc|

