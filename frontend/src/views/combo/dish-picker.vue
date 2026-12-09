<template>
  <el-transfer
    :model-value="modelValue"
    :data="transferData"
    :titles="['可选菜品', '套餐内菜品']"
    filterable
    filter-placeholder="搜索菜品名称"
    :props="{ key: 'key', label: 'label' }"
    @update:model-value="(v) => $emit('update:modelValue', v)"
  />
</template>

<script setup>
/**
 * 点单云 · 外卖点餐配送平台
 * 模块：商家端（PC 管理后台）
 * 负责人：刘添祺
 * 说明：商家登录后进入，只能看到自己店铺的分类、菜品、套餐、订单与骑手。
 */
/**
 * 页面职责：套餐里的选菜穿梭框（左可选、右已选）。
 * 关键逻辑：按名称过滤、左右移动、回传已选 id 数组。
 */
import { computed } from 'vue'

const props = defineProps({
  /** 已选菜品 id 数组 */
  modelValue: { type: Array, default: () => [] },
  /** 全部菜品：{ id, name, price } */
  dishes: { type: Array, default: () => [] }
})
defineEmits(['update:modelValue'])

/** 穿梭框要求 key 唯一且为 string/number */
const transferData = computed(() =>
  props.dishes.map((d) => ({
    key: String(d.id),
    label: `${d.name}　¥${Number(d.price).toFixed(2)}`,
    disabled: false
  }))
)
</script>

<style scoped>
:deep(.el-transfer-panel) {
  width: 230px;
}

:deep(.el-transfer) {
  display: flex;
  align-items: center;
  justify-content: center;
}

/* 菜品多时限制高度，避免弹窗超出屏幕 */
:deep(.el-transfer-panel__list) {
  height: 168px;
  overflow: auto;
  padding-top: 6px;
}

:deep(.el-transfer-panel__body) {
  height: auto;
}
</style>
