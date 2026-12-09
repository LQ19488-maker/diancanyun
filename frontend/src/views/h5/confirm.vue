<template>
  <div class="confirm-page">
    <div class="pad">
      <!-- 收货地址：没有地址时引导去新增 -->
      <div class="card addr" @click="router.push('/h5/address?select=1')">
        <div v-if="cart.address" class="addr-body">
          <div class="addr-top">
            <span class="receiver">{{ cart.address.name }}</span>
            <span class="phone">{{ cart.address.phone }}</span>
            <el-tag v-if="cart.address.tag" size="small" effect="plain">{{ cart.address.tag }}</el-tag>
          </div>
          <div class="addr-detail">{{ cart.address.detail }}</div>
        </div>
        <div v-else class="addr-empty">＋ 请选择收货地址</div>
        <span class="arrow">›</span>
      </div>

      <!-- 配送信息 -->
      <div v-if="cart.shop" class="card">
        <div class="row">
          <span class="label">店铺</span>
          <span class="value">{{ cart.shop.name }}</span>
        </div>
        <div class="row">
          <span class="label">预计送达</span>
          <span class="value">约 {{ cart.shop.deliveryTime }} 分钟</span>
        </div>
        <div class="row">
          <span class="label">备注</span>
          <el-input v-model="remark" size="small" placeholder="口味偏好、忌口" />
        </div>
      </div>

      <!-- 优惠券 -->
      <div class="card coupon-row" @click="couponVisible = true">
        <span class="label">优惠券</span>
        <span v-if="cart.coupon && cart.couponUsable" class="coupon-on">
          {{ cart.coupon.title }}　-¥{{ cart.couponDiscount.toFixed(2) }}
        </span>
        <span v-else-if="usableCoupons.length" class="coupon-tip">
          {{ usableCoupons.length }} 张可用
        </span>
        <span v-else class="coupon-tip">{{ couponsLoaded ? '暂无可用券' : '加载中…' }}</span>
        <span class="arrow small">›</span>
      </div>

      <div class="card">
        <div class="section-title">订单明细</div>
        <div v-for="it in cart.items" :key="it.key" class="line">
          <span class="n"
            >{{ it.name }}<i v-if="it.kind === 'COMBO'" class="sel">团购套餐</i>
            <i v-else-if="Object.keys(it.selection || {}).length" class="sel">
              {{ Object.entries(it.selection).map(([k, v]) => `${k}:${v}`).join(' ') }}</i
            ></span
          >
          <span class="q num">×{{ it.quantity }}</span>
          <span class="a num">¥{{ (it.price * it.quantity).toFixed(2) }}</span>
        </div>
        <div class="amounts">
          <div class="line sub">
            <span>菜品小计</span>
            <span class="num">¥{{ cart.totalAmount.toFixed(2) }}</span>
          </div>
          <div class="line sub">
            <span>配送费</span>
            <span class="num">¥{{ cart.deliveryFee.toFixed(2) }}</span>
          </div>
          <div v-if="cart.couponDiscount > 0" class="line sub discount">
            <span>优惠券（{{ cart.coupon.title }}）</span>
            <span class="num">-¥{{ cart.couponDiscount.toFixed(2) }}</span>
          </div>
          <div class="line total">
            <span>合计</span>
            <span class="num">¥{{ cart.payableAmount.toFixed(2) }}</span>
          </div>
        </div>
      </div>
    </div>

    <!-- 选券面板 -->
    <el-dialog v-model="couponVisible" title="选择优惠券" width="90%" align-center class="coupon-dialog">
      <div class="coupon-list">
        <div class="coupon-item" :class="{ on: !cart.coupon }" @click="pickCoupon(null)">
          <div class="ci-title">不使用优惠券</div>
          <div class="ci-sub">按原价支付</div>
        </div>
        <div
          v-for="c in usableCoupons"
          :key="c.id"
          class="coupon-item"
          :class="{ on: cart.coupon?.id === c.id }"
          @click="pickCoupon(c)"
        >
          <div class="ci-amount">¥{{ c.amount }}</div>
          <div class="ci-body">
            <div class="ci-title">{{ c.title }}</div>
            <div class="ci-sub">
              {{ c.threshold > 0 ? `满 ${c.threshold} 可用` : '无门槛' }} ·
              {{ c.shopId ? '限本店' : '全场通用' }}
            </div>
          </div>
        </div>
        <el-empty v-if="!usableCoupons.length" description="当前金额没有可用的券" :image-size="60" />
      </div>
      <template #footer>
        <el-button @click="couponVisible = false">关闭</el-button>
        <el-button type="primary" @click="couponVisible = false">确定</el-button>
      </template>
    </el-dialog>

    <div class="foot">
      <div class="sum">
        <span class="text-muted">应付</span>
        <span class="total">¥{{ cart.payableAmount.toFixed(2) }}</span>
      </div>
      <el-button type="primary" size="large" :loading="submitting" @click="onSubmit">提交订单</el-button>
    </div>
  </div>
</template>

<script setup>
/**
 * 点单云 · 外卖点餐配送平台
 * 模块：顾客端（手机版外卖点餐）
 * 负责人：胡粤毫
 * 说明：顾客选店铺、点单、用券、下单与订单跟踪。
 */
/**
 * 页面职责：确认订单（收货地址、店铺信息、备注、选券抵扣、金额明细、提交）。
 * 关键逻辑：loadCoupons() 只列“当前店铺 + 当前金额”能用的券 → onSubmit() 组装 payload 调 /user/order。
 * 说明：配送费不参与券抵扣；提交成功后清空购物车并跳到订单详情。
 */
import { onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import api from '@/api'
import { useCartStore } from '@/stores/cart'

const router = useRouter()
const cart = useCartStore()

const remark = ref(localStorage.getItem('dcy_h5_remark') || '')
const submitting = ref(false)

const couponVisible = ref(false)
const couponsLoaded = ref(false)
const usableCoupons = ref([])

/** 进页面先兜一个默认地址，用户少点一次 */
async function ensureAddress() {
  if (cart.address) return
  try {
    const res = await api.shop.addresses()
    const def = res.list.find((a) => a.isDefault) || res.list[0]
    if (def) cart.setAddress(def)
  } catch {
    /* 地址拉不到就让用户手动去选 */
  }
}

/** 拉当前店铺、当前金额下能用的券；金额变了要重算，所以放在 watch 里 */
async function loadCoupons() {
  if (!cart.shop || cart.isEmpty) return
  try {
    usableCoupons.value = await api.coupon.available(cart.totalAmount, cart.shop.id)
    couponsLoaded.value = true
    // 之前选的券现在用不了（比如删了菜），自动取消
    if (cart.coupon && !cart.couponUsable) cart.setCoupon(null)
  } catch {
    usableCoupons.value = []
    couponsLoaded.value = true
  }
}

function pickCoupon(c) {
  cart.setCoupon(c)
  couponVisible.value = false
  if (c) ElMessage.success(`已选券：${c.title}`)
}

async function onSubmit() {
  if (cart.isEmpty) {
    ElMessage.warning('购物车是空的')
    router.replace('/h5/shop')
    return
  }
  if (!cart.address) {
    ElMessage.warning('请先选择收货地址')
    router.push('/h5/address?select=1')
    return
  }
  submitting.value = true
  try {
    const payload = cart.toOrderPayload(remark.value)
    const order = await api.h5.submit(payload)
    cart.clear()
    localStorage.removeItem('dcy_h5_remark')
    ElMessage.success('下单成功，等待商家接单')
    router.replace(`/h5/order/${order.id}`)
  } catch (e) {
    ElMessage.error(e?.message || '下单失败，请稍后重试')
  } finally {
    submitting.value = false
  }
}

watch(
  () => [cart.totalAmount, cart.shop?.id, cart.items.length],
  loadCoupons
)

onMounted(async () => {
  await ensureAddress()
  await loadCoupons()
})
</script>

<style scoped>
.pad {
  padding: 12px 12px 96px;
}

.card {
  background: #fff;
  border-radius: 10px;
  padding: 12px;
  margin-bottom: 12px;
}

.addr {
  position: relative;
  cursor: pointer;
  padding-right: 26px;
}

.addr-top {
  display: flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
}

.receiver {
  font-weight: 600;
  color: #1f2d3d;
}

.phone {
  color: #6b7280;
}

.addr-detail {
  margin-top: 5px;
  font-size: 12px;
  color: #4b5563;
  line-height: 1.5;
}

.addr-empty {
  font-size: 13px;
  color: #1a4d8f;
}

.arrow {
  position: absolute;
  right: 12px;
  top: 50%;
  transform: translateY(-50%);
  color: #c4cad6;
  font-size: 18px;
}

.coupon-row {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  cursor: pointer;
  padding-right: 26px;
}

.coupon-on {
  font-size: 13px;
  color: #c0392b;
  font-weight: 600;
}

.coupon-tip {
  font-size: 13px;
  color: #1a4d8f;
}

.arrow.small {
  font-size: 16px;
}

.discount {
  color: #c0392b;
}

.coupon-list {
  max-height: 52vh;
  overflow-y: auto;
}

.coupon-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 10px 12px;
  border: 1px solid #e5e9f0;
  border-radius: 8px;
  margin-bottom: 8px;
  cursor: pointer;
}

.coupon-item.on {
  border-color: #1a4d8f;
  background: #f4f8fd;
}

.ci-amount {
  width: 62px;
  flex: none;
  text-align: center;
  font-size: 18px;
  font-weight: 700;
  color: #c0392b;
}

.ci-body {
  flex: 1;
  min-width: 0;
}

.ci-title {
  font-size: 13px;
  font-weight: 600;
  color: #1f2d3d;
}

.ci-sub {
  margin-top: 2px;
  font-size: 11px;
  color: #9aa3b2;
}

.row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  padding: 4px 0;
}

.label {
  font-size: 13px;
  color: #6b7280;
  flex: none;
}

.value {
  font-size: 13px;
  color: #1f2d3d;
}

.section-title {
  font-size: 13px;
  color: #6b7280;
  margin-bottom: 8px;
}

.line {
  display: flex;
  align-items: baseline;
  gap: 8px;
  padding: 8px 0;
  border-bottom: 1px solid #f5f7fa;
  font-size: 13px;
}

.n {
  flex: 1;
  min-width: 0;
  color: #1f2d3d;
}

.sel {
  display: block;
  margin-top: 2px;
  font-size: 11px;
  color: #b45309;
  font-style: normal;
}

.q {
  width: 40px;
  text-align: right;
  color: #6b7280;
}

.a {
  width: 74px;
  text-align: right;
  color: #1f2d3d;
}

.amounts {
  margin-top: 8px;
}

.line.sub {
  border: none;
  padding: 3px 0;
  color: #6b7280;
}

.line.total {
  border: none;
  font-size: 15px;
  font-weight: 600;
  color: #c0392b;
}

.foot {
  position: fixed;
  left: 50%;
  transform: translateX(-50%);
  bottom: 56px;
  width: 100%;
  max-width: 480px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  padding: 8px 12px;
  background: #fff;
  border-top: 1px solid #eef1f6;
  box-shadow: 0 -4px 12px rgba(31, 45, 61, 0.06);
  z-index: 15;
}

.sum {
  display: flex;
  align-items: baseline;
  gap: 6px;
}

.total {
  font-size: 18px;
  font-weight: 700;
  color: #c0392b;
  font-variant-numeric: tabular-nums;
}
</style>
