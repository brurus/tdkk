# 台钓开口 · TDKK

根据天气判断「鱼开口黄金时间」的 iOS App —— 面向台钓钓手，输入位置即得 24 小时开口指数曲线、黄金/垃圾窗口清单与逐时因子拆解。

## 功能

- **开口看板**：最佳窗口 Hero 卡、气象概览（温压风水、日出日落、昼夜温差）、24 小时开口指数曲线、窗口清单（仅列出 ≥62 分的可出钓窗口）、当前时刻六因子拆解
- **鱼护**：出钓记录（时间/地点/鱼种/渔获/有口）+ 回测统计（有口率、模型分数与实际渔获的皮尔逊相关）
- **算法与资料**：评分模型说明、2025 学术文献与台钓鱼种专论索引

## 评分模型 v2.2

六因子加权：水温 26% / 气压趋势 22% / 时段 15% / 风力风向 14% / 天气 13% / 温差·稳定 10%
- 高斯温度响应曲线（按鱼种最适温带，冷水鱼峰温冷移 0.8℃）
- 气压双窗口变压（3h×75% + 6h×25%），陡变惩罚
- 晨昏高斯钟形 + 夜行鱼种独立夜峰
- EMA 水温估计（48h×0.85 + 当前×0.15）
- 热胁迫累积衰减（超温小时数×1.2%，下限 0.85）
- 溶氧差异化（鲢鳙敏感 / 鲤鱼耐低氧）
- 输出三点保形平滑

## 环境

- iOS 27 · Xcode 27 · SwiftUI Liquid Glass（`.glassEffect` / `.glassEffectID` / `.reorderable`）
- 无第三方依赖，天气数据来自 Open-Meteo
- CI：GitHub Actions（push main 自动出 unsigned IPA artifact）

## 构建

```bash
xcodebuild build -project FishingWindow.xcodeproj -scheme FishingWindow \
  -configuration Release -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator'
```

图标内置浅色 / 深色两种外观变体，系统切换深色模式自动更换。
