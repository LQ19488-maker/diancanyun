<template>
  <el-tag :type="meta.type" size="small" effect="light" disable-transitions>
    {{ meta.text }}
  </el-tag>
</template>

<script setup>
/**
 * 点单云 · 外卖点餐配送平台
 * 模块：公共基础（三类使用者共用）
 * 负责人：刘添祺
 * 说明：路由、状态管理、接口封装、通用组件与常量，三端共用，改动前先确认影响范围。
 */
import { computed } from 'vue'
import { statusOf } from '@/constants/enums'

const props = defineProps({
  /** 状态字典，例如 EMPLOYEE_STATUS_MAP */
  map: { type: Object, required: true },
  /** 当前值（可以是数字、字符串或后端枚举 key） */
  value: { type: [String, Number], default: '' }
})

const meta = computed(() => statusOf(props.map, props.value))
</script>
