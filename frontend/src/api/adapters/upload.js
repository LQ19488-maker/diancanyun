/**
 * 点单云 · 外卖点餐配送平台
 * 模块：公共基础（三类使用者共用）
 * 负责人：刘添祺
 * 说明：路由、状态管理、接口封装、通用组件与常量，三端共用，改动前先确认影响范围。
 */

import { request } from '../http'
import { adminUrl } from '../urls'

/**
 * 图片上传。
 * 真实后端：POST /admin/upload（multipart，字段名 file）→ { url }
 * 演示环境不走这里（ImageUpload 组件本地转 base64）。
 */
export default {
  async image(file) {
    const fd = new FormData()
    fd.append('file', file)
    const d = await request({
      url: adminUrl('/upload'),
      method: 'post',
      data: fd,
      headers: { 'Content-Type': 'multipart/form-data' }
    })
    return d?.url || ''
  }
}
