#!/bin/bash


DEPLOYER_KEY_STORE=$1
DEPLOYER_PASSWORD_FILE=$2

echo "start using config file: '.env' ..."

source .env

export DEPLOY_TEMPLETE_RESULT_FILE=".deploy_templete_result"
# clear old result file
rm -rf ${DEPLOY_TEMPLETE_RESULT_FILE}

export DEPLOYER=$(cast wallet address --keystore ${DEPLOYER_KEY_STORE} --password-file ${DEPLOYER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load deployer wallet keystore"
    exit 1
fi


echo "start deploy contract ..."

forge script script/deployment/DeployTemplete.s.sol:DeployTempleteScript  --rpc-url $BLOCK_CHAIN_NET_RPC_URL --broadcast --verify -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${DEPLOYER_KEY_STORE} --password-file ${DEPLOYER_PASSWORD_FILE}  --sender $DEPLOYER  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to deploy contract"
    exit 1
fi

cat >> ${DEPLOY_TEMPLETE_RESULT_FILE} <<EOF
Deployer=${DEPLOYER}
EOF
