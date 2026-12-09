<template>
  <!-- 中文语言包：分页的“前往 / 条每页”、日期选择器等文案才会是中文 -->
  <el-config-provider :locale="zhCn">
    <router-view />
  </el-config-provider>
</template>

<script setup>
/**
 * 点单云 · 外卖点餐配送平台
 * 模块：公共基础（三类使用者共用）
 * 负责人：刘添祺
 * 说明：路由、状态管理、接口封装、通用组件与常量，三端共用，改动前先确认影响范围。
 */
import zhCn from 'element-plus/es/locale/lang/zh-cn'
</script>
