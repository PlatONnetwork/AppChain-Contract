#!/bin/bash


CREATER_KEY_STORE=$1
CREATER_PASSWORD_FILE=$2

echo "start using config file: '.env' ..."

source .env

export QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE=".quickstart_testnet_childchain_result"

export CREATER=$(cast wallet address --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load creater wallet keystore"
    exit 1
fi


echo "start deploy contract ..."

forge script script/create/TestnetQuickStart.s.sol:TestnetQuickStartScript --rpc-url $BLOCK_CHAIN_NET_RPC_URL --broadcast --verify -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE}  --sender $CREATER  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to deploy contract"
    exit 1
fi

cat >> ${QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE} <<EOF
Creater=${CREATER}
EOF
