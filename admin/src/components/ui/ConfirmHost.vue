<script setup lang="ts">
import { confirmRequest, settleConfirm } from '@/composables/confirm'
import AppButton from './AppButton.vue'
import AppModal from './AppModal.vue'
</script>

<template>
  <AppModal :open="Boolean(confirmRequest)" :title="confirmRequest?.title ?? ''" size="sm" dismissible @close="settleConfirm(false)">
    <p v-if="confirmRequest?.message" class="confirm__text">{{ confirmRequest.message }}</p>
    <p v-for="(line, index) in confirmRequest?.details ?? []" :key="index" class="confirm__details">{{ line }}</p>
    <template #footer>
      <AppButton variant="ghost" autofocus @click="settleConfirm(false)">
        {{ confirmRequest?.cancelText ?? 'Отмена' }}
      </AppButton>
      <AppButton :variant="confirmRequest?.danger ? 'danger-solid' : 'teal'" @click="settleConfirm(true)">
        {{ confirmRequest?.confirmText ?? 'Подтвердить' }}
      </AppButton>
    </template>
  </AppModal>
</template>

<style scoped>
.confirm__text {
  color: var(--ink);
  font-size: 15.5px;
}

.confirm__details {
  color: var(--muted);
  font-size: 14px;
}
</style>
