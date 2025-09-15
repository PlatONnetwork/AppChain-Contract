# Deployment Templete Contracts

## Deployment

1. Modify each value in the `./config/deploy_templete` file.

2. Execute script：



**script**

./deploy_templete.sh ${deployer_keystore_path} ${password_path} ${registry_manager_owner_keystore_path} ${registry_manager_owner_password_path}

**example**

```sh 
# deployer:                 ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894    address: 0x4779472533Ed1B8Fe6d6E0d212F2aA02Ffd84b9F
# registry_manager_owner:   ./75a8f9b1-73cc-4d57-952d-673efe1efee2    address: 0x62953f9213f899f2A51680C2fBB4282a2591bfc8
./deploy_templete.sh ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894 ./password ./75a8f9b1-73cc-4d57-952d-673efe1efee2 ./password
```

## .env description

|param name|description|example|
|---|---|---|
|BLOCK_CHAIN_NET_RPC_URL|RCP URL of the target blockchain network|https://devnet2openapi.platon.network/rpc|
|REGISTRY_MANAGER_OWNER|The owner account of RegistryManager|0x...|



