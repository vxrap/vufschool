<script setup lang="ts">
import { nextTick, ref, watch } from 'vue'
import { dismiss, pauseToast, resumeToast, toasts, type ToastTone } from '@/composables/toast'
import AppIcon from './AppIcon.vue'
import type { IconName } from './icons'

// Контейнер — popover="manual": так уведомления видны и поверх открытого <dialog> (верхний слой).
const host = ref<HTMLElement>()
const supportsPopover = typeof HTMLElement !== 'undefined' && 'showPopover' in HTMLElement.prototype

// Для скринридеров — отдельные постоянные live-регионы (содержимое popover может быть скрыто).
const politeText = ref('')
const assertiveText = ref('')

const ICON: Record<ToastTone, IconName> = { success: 'check-circle', error: 'alert', info: 'info' }

watch(toasts, async (list, previous) => {
  const added = list.filter((toast) => !previous?.some((old) => old.id === toast.id))
  for (const toast of added) {
    if (toast.tone === 'error') assertiveText.value = toast.message
    else politeText.value = toast.message
  }
  await nextTick()
  const el = host.value
  if (!el || !supportsPopover) return
  const isOpen = el.matches(':popover-open')
  if (!list.length) {
    if (isOpen) el.hidePopover()
    return
  }
  // Повторный показ поднимает контейнер над диалогами, открытыми позже него.
  if (isOpen && added.length) el.hidePopover()
  if (!el.matches(':popover-open')) el.showPopover()
})
</script>

<template>
  <div class="sr-only" aria-live="polite">{{ politeText }}</div>
  <div class="sr-only" aria-live="assertive">{{ assertiveText }}</div>
  <div ref="host" class="toasts" :popover="supportsPopover ? 'manual' : undefined">
    <div
      v-for="toast in toasts"
      :key="toast.id"
      class="toast"
      :class="`toast--${toast.tone}`"
      @mouseenter="pauseToast(toast.id)"
      @mouseleave="resumeToast(toast.id)"
    >
      <AppIcon :name="ICON[toast.tone]" class="toast__icon" />
      <p class="toast__text">{{ toast.message }}</p>
      <button type="button" class="toast__close" aria-label="Закрыть уведомление" @click="dismiss(toast.id)">
        <AppIcon name="close" :size="16" />
      </button>
    </div>
  </div>
</template>

<style scoped>
.toasts {
  position: fixed;
  inset: auto 20px 20px auto;
  z-index: 1000;
  display: flex;
  flex-direction: column;
  gap: 8px;
  width: min(400px, calc(100vw - 32px));
  height: auto;
  margin: 0;
  padding: 0;
  border: 0;
  background: transparent;
  overflow: visible;
  color: inherit;
}

.toasts:not([popover]):empty {
  display: none;
}

.toast {
  display: flex;
  align-items: flex-start;
  gap: 10px;
  padding: 12px 12px 12px 14px;
  border-radius: 14px;
  background: var(--ink);
  color: #fff;
  box-shadow: 0 16px 40px -12px rgba(15, 42, 54, 0.5);
  font-size: 14.5px;
  line-height: 1.45;
  animation: toast-in 0.18s ease-out;
}

.toast__icon {
  margin-top: 1px;
}

.toast--success .toast__icon {
  color: #7fe0b5;
}

.toast--error {
  background: #7a1c16;
}

.toast--error .toast__icon {
  color: #ffd2cd;
}

.toast--info .toast__icon {
  color: var(--sun);
}

.toast__text {
  flex: 1;
  min-width: 0;
  overflow-wrap: anywhere;
  padding-top: 1px;
}

.toast__close {
  display: grid;
  place-items: center;
  flex: none;
  width: 28px;
  height: 28px;
  margin: -3px -3px 0 0;
  border: 0;
  border-radius: 8px;
  background: transparent;
  color: rgba(255, 255, 255, 0.7);
}

.toast__close:hover {
  background: rgba(255, 255, 255, 0.12);
  color: #fff;
}

@keyframes toast-in {
  from {
    opacity: 0;
    transform: translateY(8px);
  }
}

@media (max-width: 640px) {
  .toasts {
    inset: calc(var(--topbar-h) + 8px) 12px auto 12px;
    width: auto;
  }
}
</style>
