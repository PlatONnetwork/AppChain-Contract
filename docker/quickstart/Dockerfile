FROM ghcr.io/foundry-rs/foundry:nightly-67ab8704476d55e47545cf6217e236553c427a80

RUN apk add curl bash curl-dev

WORKDIR /Appchain-Contracts

COPY . .

RUN cp docker/quickstart/.env .
RUN cp docker/quickstart/start.sh .
RUN cp docker/quickstart/testnetQuickStartGenesisValidatorKeys.json .
RUN forge build
