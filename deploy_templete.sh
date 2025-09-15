#!/bin/bash


function checkAndSetRole()
{
    role=$1
    value=$2
    if [ -z "${!role}" ]
    then
        export ${role}=${value}
    fi
}

DEPLOYER_KEY_STORE=$1
DEPLOYER_PASSWORD_FILE=$2
INITIALIZER_KEY_STORE=$3
INITIALIZER_PASSWORD_FILE=$4



export DEPLOY_TEMPLETE_RESULT_FILE=".deploy_templete_result"
# clear old config file and result file
rm -rf .env
rm -rf ${DEPLOY_TEMPLETE_RESULT_FILE}


echo "start using config file: '.env' ..."

cp ./config/deploy_templete .env

source .env




export DEPLOYER=$(cast wallet address --keystore ${DEPLOYER_KEY_STORE} --password-file ${DEPLOYER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load deployer wallet keystore"
    exit 1
fi

export INITIALIZER=$(cast wallet address --keystore ${INITIALIZER_KEY_STORE} --password-file ${INITIALIZER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load initializer wallet keystore"
    exit 1
fi




# check if each item has a value set, otherwise the specified value will be assigned
checkAndSetRole REGISTRY_MANAGER_OWNER ${INITIALIZER}



echo "start deploy contract ..."

forge script script/deployment/DeployTemplete.s.sol:DeployTempleteScript  --rpc-url ${BLOCK_CHAIN_NET_RPC_URL} --broadcast -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${DEPLOYER_KEY_STORE} --password-file ${DEPLOYER_PASSWORD_FILE}  --sender ${DEPLOYER}  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to deploy contract"
    exit 1
fi


# Deploy script will add PROXY_CONTRACT
source ${DEPLOY_TEMPLETE_RESULT_FILE}

export REGISTRY_MANAGER_PROXY=${RegistryManagerProxy}


echo "start initialize contract ..."

forge script script/initialize/InitializeTemplete.s.sol:InitializeTempleteScript  --rpc-url ${BLOCK_CHAIN_NET_RPC_URL} --broadcast -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${INITIALIZER_KEY_STORE} --password-file ${INITIALIZER_PASSWORD_FILE}  --sender ${INITIALIZER}  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to initialize contract"
    exit 1
fi


cat >> ${DEPLOY_TEMPLETE_RESULT_FILE} <<EOF
Deployer=${DEPLOYER}
Initializer=${INITIALIZER}
EOF
