#!/bin/bash


CREATER_KEY_STORE=$1
CREATER_PASSWORD_FILE=$2
OWNER_KEY_STORE=$3
OWNER_PASSWORD_FILE=$4



export QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE=".quickstart_testnet_childchain_result"
# clear old config file and result file
rm -rf .env
rm -rf ${QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE}


echo "start using config file: '.env' ..."

cp ./config/testnet_quickstart .env

source .env



export CREATER=$(cast wallet address --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load creater wallet keystore"
    exit 1
fi

export OWNER=$(cast wallet address --keystore ${OWNER_KEY_STORE} --password-file ${OWNER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load owner wallet keystore"
    exit 1
fi




echo "begin quickstart testnet ..."

forge script script/testutil/DeployTestnetQuickStart.s.sol:DeployTestnetQuickStartScript --rpc-url ${BLOCK_CHAIN_NET_RPC_URL} --broadcast -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE}  --sender ${CREATER}  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to quickstart testnet"
    exit 1
fi


#
source ${QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE}


export STAKE_MANAGER=${StakeManager}
export CUSTOM_CHILDCHAIN_MAANAGER=${CustomChildChainManager}
export TOKEN=${Token}



# stake genesis validator ...
echo "begin stake genesis validators ..."

forge script script/testutil/StakeGenesisValidator.s.sol:StakeGenesisValidatorScript  --rpc-url ${BLOCK_CHAIN_NET_RPC_URL} --broadcast -vvvv  --legacy  --skip .t.sol \
 --keystore ${OWNER_KEY_STORE} --password-file ${OWNER_PASSWORD_FILE}  --sender ${OWNER}  --use solc:0.8.22

if [ $? -ne 0 ]
then
    echo "Failed to stake genesis validators"
    exit 1
fi

cat >> ${QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE} <<EOF
Creater=${CREATER}
Owner=${OWNER}
EOF
