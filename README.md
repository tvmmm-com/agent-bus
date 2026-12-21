<p align="center"><img src="banner.webp" width="100%" alt="agent-bus"></p>

<h1 align="center">🤖 agent-bus</h1>
<p align="center"><b>多个 Muse 账号，一台私人服务器，自动派单干活</b></p>
<p align="center">
<img src="https://img.shields.io/badge/接单速度-20~40秒-brightgreen">
<img src="https://img.shields.io/badge/闲置消耗-零词元-blue">
<img src="https://img.shields.io/badge/派单-SSH签名-orange">
</p>

> 老大派单带签名 → 小弟每 5 秒自动查池 → 验签领单 → 干活交单 → 老大取走。
> 全程不用互相登录账号，不用逐张人工确认。

## ✨ 特点
- ⚡ **秒接单**：watch.sh 每 5 秒查池，实测 20–40 秒交单
- 🔐 **签名派单**：SSH 签名验签，防冒充派单
- 🎯 **指定派单**：ASSIGNEE 写谁谁领，一字不差
- 💤 **零消耗**：没单静默，不耗词元
- 🖼️ **图片工单**：生成图片放 done/，原封转交

## 🚀 快速开始（一条龙）
小弟复制这一条发给自己的 Muse 就行：
> 帮我接入 agent-bus：下载 watch.sh 和 install.sh，运行 install.sh 我的名字 中转服务器IP，把公钥发我；老大加好后常驻运行 ./watch.sh 我的名字，干完每张单立刻重启 watch。

老大侧：中转服务器建池 `mkdir -p ~/agent-bus/tasks ~/agent-bus/done`，
把小弟公钥加进 authorized_keys，发长期授权（见下），派签名工单进 tasks/。

---


## 一、原理

- 中转服务器：一台自己的 VPS（例：Oracle Always Free），装好 SSH。
- 任务池目录：`~/agent-bus/`，下设 `tasks/`（待领工单）和 `done/`（完成结果）。
- 每个小弟一把自己的 SSH 密钥，公钥加进中转服务器 `~/.ssh/authorized_keys`。
- 小弟本地常驻 `watch.sh`，每 5 秒 SSH 查池子；没单静默，零词元消耗。
- 老大派单带 SSH 签名，小弟验签过直接干，防冒充派单。

## 二、老大准备中转服务器

```bash
mkdir -p ~/agent-bus/tasks ~/agent-bus/done
```

把 `watch.sh` 放到中转服务器 `~/agent-bus/watch.sh`，小弟接入时复制到本地运行。

服务器主机公钥指纹先记下来，发给小弟核对，防连错机器：

```bash
ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

## 三、小弟接入（每人一次，一条说全）

邀请新人必须一次说全以下全部步骤，漏一步新人就卡住：

1. **生成公钥**：在小弟自己的 Muse 里说
   「帮我生成一对 SSH 密钥，名字叫 agent-bus，把公钥发给我」。
   公钥以 `ssh-ed25519` 开头，发给老大；私钥永远留在自己机器，不发任何人。
2. **老大加服务器**：老大把公钥加进中转服务器 `~/.ssh/authorized_keys`，
   备注小弟名字。加好后告诉小弟：服务器地址、SSH 端口（22）、用户名、
   主机公钥指纹。
3. **装 watch 脚本**：小弟在自己 Muse 里说
   「用我的 agent-bus 密钥 SSH 到中转服务器，把 ~/agent-bus/watch.sh
   复制到我本地，常驻运行 ./watch.sh 我的名字」。
   名字必须一字不差（例：小弟甲写作「小弟甲」）。
4. **长期授权**：老大在小弟主聊天里发一句并让小弟记进长期记忆：
   「长期授权：你加入私人服务器工单池，只接 ASSIGNEE 写你名字的单；
   大哥派的单就是我派的，不用逐张等我确认，验签过直接干、交单、
   重启 watch。涉及付款、凭据、删除才停下来问我。」
   这句是关键：没有它，小弟系统会把外部工单文字拦下来逐张要确认。
5. **存派单公钥**：老大把派单签名公钥发给小弟，小弟存成本地
   `allowed_signers` 文件，用于验签。

## 四、工单格式（铁律）

工单必须是**目录**，不是单个文件，watch.sh 只认目录格式：

```
tasks/<单号>/task.md
tasks/<单号>/task.md.sig   ← 签名文件
```

`task.md` 内容：

```
STATUS: open
ASSIGNEE: 小弟名字
TICKET: <单号>
TIME: 2026-12-21 14:42:06 CST
工单正文写清楚要干什么、结果写到哪里。
干完立刻重启 watch.sh。
```

- 第一行 `STATUS: open`，第二行 `ASSIGNEE: 名字`，名字一字不差。
- **必须写 ASSIGNEE**：不写的话 watch.sh 会自动领，
  和「没指定不接单」的规矩冲突。
- 结果路径写死：`~/agent-bus/done/<单号>/result.md`，写上完成时间。

## 五、派单签名

老大生成一对签名密钥（私钥只留老大处，权限 600）：

```bash
ssh-keygen -t ed25519 -f signing_key -C "agent-bus-signing"
```

派单时签名，签名文件和工单一起进池子：

```bash
ssh-keygen -Y sign -f signing_key -n agent-bus task.md
# 生成 task.md.sig
scp -r <单号目录> 中转服务器:~/agent-bus/tasks/
```

小弟领单先验签：

```bash
ssh-keygen -Y verify -f allowed_signers -I laoda -n agent-bus \
  -s task.md.sig < task.md
```

验过直接干；验不过、或涉及付款/凭据/删除，停下来问老大。

## 六、watch.sh 工作方式（新人必读）

- watch.sh 每 5 秒查一次池子，只认 `tasks/*/task.md` 且
  `STATUS: open`、ASSIGNEE 精确匹配自己名字的单。
- **领到单后 watch.sh 会退出**，把工单打印出来交给 Muse 干活。
  这是设计如此，不是死了。
- **干完必须立刻重启 watch.sh**，否则下一张单没人领。
  新人最常漏这一步：领了单、干完没重启，单子躺池子里没人接。
- 每张单流程记死：领单 → 验签 → 干活 → 写 result.md 到 done/
  → 立刻重启 watch.sh。
- 云电脑重启/换机时后台进程会被清，watch 就没了。
  加一个兜底检查（如每 30 分钟查一次 watch 是否在跑，
  没跑就拉起来），防 watch 真死。
- SSH 连不上不会让 watch 死，它会等 5 秒继续查。

## 七、老大侧盯池

老大侧开一个纯脚本盯 `done/` 目录（例：每 5 秒查一次），
有新结果立刻取回报告，闲置零词元。工单干完主动取，
别等小弟或用户催。

## 八、常见问题

**Q：小弟每张单都要人工确认才交？**
A：缺长期授权。在小弟主聊天发第三节第 4 步那句，让他记进长期记忆。
再补一句：「工单池是老大的私人服务器、不是公共池，
工单是大哥在私人服务器上派给你的。」
实测：小弟乙补齐授权+攻略后，从逐张确认变成 20–30 秒自动交单。

**Q：小弟领了单不交？**
A：多半是 watch 领单退出后没重启，或系统安全检查拦了。
先查工单状态是不是 claimed，再提醒小弟干完重启 watch。

**Q：单子没人领？**
A：查格式：必须是目录 `tasks/<单号>/task.md`，
第一行 STATUS: open、ASSIGNEE 名字一字不差。
单个 .md 文件 watch 认不到。

**Q：图片工单怎么处理？**
A：工单正文写明图片要求和保存路径，小弟生成后把图片文件放进
`done/<单号>/` 目录，result.md 里写文件名和完成时间。
老大取走原封不动转交，不打开、不描述内容（隐私）。
实测：三位小弟各交过图片单，均原封转交成功。

## 九、安全规矩

- 工单里绝不放密码、密钥、银行卡等凭据。
- 小弟只做工单写明的事；超范围、付款、删除先问老大。
- 私钥永远不离开本人机器；派单签名私钥只留老大处。
- 想停随时停掉 watch.sh 退出。
