# APPCHAIN CONTRACTS

[![Foundry][foundry-badge]][foundry]

[foundry]: https://getfoundry.sh/
[foundry-badge]: https://img.shields.io/badge/Built%20with-Foundry-FFDB1C.svg

## Overview

This repository is implementation of Appchain Protocol Contracts.

## Prerequisites

### Install Foundry

This project was built using [Foundry](https://book.getfoundry.sh/). Refer to installation instructions [here](https://github.com/foundry-rs/foundry#installation).

### Install dependencies
- Run `cd appchain-contracts` enter the project root directory.
- Run `git submodule update --init --recursive` to update/download all libraries.
- Run `forge install` to install any additional dependencies.

### VSCode IDE Setup
- Install solidity extension https://marketplace.visualstudio.com/items?itemName=juanblanco.solidity
- Navigate to a .sol file 
- Right-click, select `Solidity: Change global compiler version (Remote)`
- Select 0.7.6
- Install solhint extension https://marketplace.visualstudio.com/items?itemName=idrabenia.solidity-solhint

## Testing

Run `runUnitTest.sh` to run test using installed forge cli.


## Deployment

1. If you want to deploy the templete contracts on the rootchain, please refer [here](./docs/deploy_templete.md).


## notes


```
keystore: ./62d63dd4-bfb3-451e-b4d7-b9c75b02a894    address: 0x4779472533Ed1B8Fe6d6E0d212F2aA02Ffd84b9F
keystore: ./75a8f9b1-73cc-4d57-952d-673efe1efee2    address: 0x62953f9213f899f2A51680C2fBB4282a2591bfc8
```
