# Calculus Singularity

## 游戏简介

> Proof as Push, Propositions as Boxes

Calculus Singularity 是一款把**逻辑证明**抽象成**推箱子解谜**的实验性作品：玩家扮演演算者「λ」，通过推动带有命题符号的盒子，让棋盘上的推演链条严格对应自然演绎中的合取、蕴含、否定与投影等推理规则。这种具象化的类比把枯燥的证明过程转化为空间直觉：玩家既要规划路线，又要在脑中模拟命题的化简过程，逐渐体会推箱子与自然演绎之间「推 = 证」的对应关系。

## 操作说明

- `WASD / 方向键`：移动 λ 玩家，推动命题盒子，触发逻辑化简。
- `Z`：撤销上一步移动，方便倒推自己的证明。
- `R`：重置当前关卡，回到初始命题布局。
- `Esc` 或右上角的 `Menu` 打开临时菜单。回放、控制说明、关卡列表和编辑器都在菜单里。
- `B` 打开备份列表，可以保存当前状态或恢复之前的备份。
- 悬停、聚焦或点按当前房间的方块和空目标，可以在棋盘下方查看完整公式。目标的绿色实线表示匹配，红色虚线表示放错。
- 通关后可用 `Next Level` 继续。自定义关卡可以在编辑器中导入或导出 JSON。
- BiliBili 视频演示: [一个受形式逻辑启发的小游戏](https://www.bilibili.com/video/BV1wTCJBaEjB)

## 本地开发

需要 MoonBit 工具链（已用 `moonc v0.10.21` 验证）、Node.js 20.x（20.19 起）或 22.12 及以上版本，以及 pnpm。

```sh
pnpm install --frozen-lockfile
pnpm dev
```

默认地址是 [localhost:3000](http://localhost:3000)。`moon test` 运行测试。`pnpm build` 生成 `dist/`，可用 `pnpm preview` 预览。

## 技术特色

- **Proof Engine in MoonBit**：全部规则（碰撞、合并、历史、关卡 DSL）由 Moonbit 编写，导出为 `cs.js` 供前端调用，保证推理过程可验证、可复现。
- **Elm Architecture 的跨语言实现**：MoonBit 负责 Model/Update，TypeScript 只拿到 `ViewModel` 并用 Pixi.js 渲染，逻辑与视图完全解耦。
- **Pixi.js + Vite 的高性能前端**：网格、盒子、玩家、目标层均使用 Pixi 容器渲染，配合 Vite 模块热替换与 Rollup 拆分提升开发体验。
- **可视化备份系统**：任意时刻保存 Proof Backup，缩略图由 WebGL 渲染结果截屏，帮助玩家尝试分支证明，并且可以随时撤销移动，给予玩家充分的探索自由度。

## 团队

- Logorhythms (逻辑旋律) @[CAIMEOX](https://github.com/CAIMEOX)
