#!/bin/bash


CREATER_KEY_STORE=$1
CREATER_PASSWORD_FILE=$2

export CREATER=$(cast wallet address --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE})

if [ $? -ne 0 ]
then
    echo "Failed to load creater wallet keystore"
    exit 1
fi



export CREATE_CHILDCHAIN_RESULT_FILE=".create_childchain_result"
# clear old config file and result file
rm -rf .env
rm -rf ${CREATE_CHILDCHAIN_RESULT_FILE}


echo "start using config file: '.env' ..."

cp ./config/create_childchain .env

source .env 



echo "start deploy contract ..."

forge script script/create/CreateChildchain.s.sol:CreateChildchainScript  --rpc-url $BLOCK_CHAIN_NET_RPC_URL --broadcast -vvvv  --via-ir  --legacy  --skip .t.sol \
 --keystore ${CREATER_KEY_STORE} --password-file ${CREATER_PASSWORD_FILE}  --sender $CREATER  --use solc:0.8.22 

if [ $? -ne 0 ]
then
    echo "Failed to deploy contract"
    exit 1
fi

cat >> ${CREATE_CHILDCHAIN_RESULT_FILE} <<EOF
Creater=${CREATER}
EOF
