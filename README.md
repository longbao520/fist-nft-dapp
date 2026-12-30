# FIST · FNFT — 国潮神兽 NFT DApp（开源）

一个从零手搓的完整 Web3 闭环：**币 → NFT → 质押产币 → Swap 兑换**，全部跑在 BSC 测试网（chainId 97），无真实价值，练手与学习用途。

在线体验：https://web3.yzz.me/dapp/

## 这是什么

- **FIST**：ERC-20 代币，固定总量 1,000,000 枚，无增发、无黑名单、无税、无暂停。
- **FNFT**：ERC-721 国潮神兽 NFT，全球限量 1000 张，Mint 价 100 FIST。八大神兽（青龙、白虎、朱雀、玄武、麒麟、貔貅、五爪金龙、凤凰），五档稀有度：普通 550 / 稀有 280 / 史诗 120 / 传说 40 / 神话 10，属性在 Mint 前已定死并公开（见 `nft-server/manifest.json`）。
- **质押**：质押 1 张 FNFT 每天产 10 FIST，按秒累计；奖励池 100,000 FIST，产完即停、不增发；随时领取、随时赎回；合约无 owner、无管理员提款后门。
- **动态进化**：按累计质押时长分五档——青铜 → 白银（1 小时）→ 黄金（1 天）→ 钻石（7 天）→ 传奇（30 天），前端从链上质押事件计算，赎回再质押不清零。
- **FistSwap**：FIST/tBNB 恒定乘积兑换池，0.3% 手续费归 LP；无 Router、用户直连池子合约；无管理员后门；兑换带滑点保护与价格影响提示。

## 已部署地址（BSC 测试网）

| 合约 | 地址 |
| --- | --- |
| FIST | `0x3e2374014f2b9bb022cb1fdb84f49c515b6ec186` |
| FNFT | `0x21f1cda029b3d03cc085e0b82ed2cd3b1e3c62ce` |
| 质押 | `0xb2e16811943bd8367c79e133b368e4e593cb4da6` |
| 兑换池 | `0x401f282523d76e5dbe7758fa2368c6729cecfa88` |

## 仓库结构

```
frontend/index.html        DApp 前端（单文件，五页签：Mint / 我的 NFT / 质押 / Swap / 数据）
contracts/FistTestToken.sol    FIST 代币
contracts/FistNFT.sol          FNFT
contracts/FistNFTStaking.sol   质押
contracts/FistSwapPool.sol     兑换池
deploy/deploy.html             一键部署 FIST + FNFT（字节码内嵌，浏览器里签名部署）
deploy/deploy-staking.html     一键部署质押合约
deploy/deploy-swap.html        一键部署兑换池并注入初始流动性
nft-server/meta.php            NFT 元数据动态生成（metadata/{id}.json）
nft-server/img.php             NFT 图片动态生成（images/{id}.jpg）
nft-server/manifest.json       1000 张的稀有度与属性清单（Mint 前公开）
nft-server/generate.py         元数据生成脚本
```

神兽底图（8 张 jpg）未随仓库分发，在线版在 `web3.yzz.me/dapp/nft/bases/`；自己部署时把同名图片放进 `nft/bases/` 即可，前端与 `img.php` 按相对路径引用。

## 自己跑起来

1. 用任意静态服务器托管 `frontend/index.html`（图片放 `nft/bases/`、元数据服务放 `nft/`，或改前端里的相对路径）。
2. 浏览器装 MetaMask，切到 BSC 测试网（chainId 97），领一点 tBNB 做 Gas。
3. 想部署自己的一套：打开 `deploy/` 下三张部署页，依次签名部署，把新合约地址填进前端顶部的地址常量。

## 安全说明

- 测试网练手项目，**不要转入真实资产**；合约未经独立审计，不要直接搬上主网承载真实资金。
- 本页永远不会向你要助记词或私钥；任何索要助记词的页面都是钓鱼。
- 签名前核对：交互的合约地址是否为上面四个之一、授权金额是否与页面显示一致。

## License

MIT
