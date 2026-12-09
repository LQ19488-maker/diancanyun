/**
 * 点单云 · 外卖点餐配送平台
 * 模块：公共基础（三类使用者共用）
 * 负责人：刘添祺
 * 说明：路由、状态管理、接口封装、通用组件与常量，三端共用，改动前先确认影响范围。
 */

import { request } from '../http'
import { adminUrl } from '../urls'

/** 统计看板：营业额、订单量、客单价、完成率 + 三类图表数据 */
export function toOverview(d = {}) {
  return {
    turnover: Number(d.turnover ?? 0),
    orderCount: Number(d.orderCount ?? 0),
    avgPrice: Number(d.avgPrice ?? 0),
    finishRate: Number(d.finishRate ?? 0),
    trend: d.trend || [],
    statusDist: d.statusDist || [],
    hotDishes: d.hotDishes || []
  }
}

export default {
  async overview(params = {}) {
    return toOverview(await request({ url: adminUrl('/statistics/overview'), method: 'get', params }))
  },
  toOverview
}
