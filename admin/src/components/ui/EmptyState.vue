<script setup lang="ts">
import AppIcon from './AppIcon.vue'
import type { IconName } from './icons'

withDefaults(defineProps<{ title: string; text?: string; icon?: IconName; compact?: boolean }>(), {
  text: undefined,
  icon: 'inbox',
  compact: false,
})
</script>

<template>
  <div class="empty" :class="{ 'empty--compact': compact }">
    <span class="empty__icon"><AppIcon :name="icon" :size="26" /></span>
    <p class="empty__title">{{ title }}</p>
    <p v-if="text || $slots.text" class="empty__text"><slot name="text">{{ text }}</slot></p>
    <div v-if="$slots.default" class="empty__actions"><slot /></div>
  </div>
</template>

<style scoped>
.empty {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
  gap: 8px;
  padding: 48px 20px;
  border: 1.5px dashed var(--line-2);
  border-radius: var(--r);
  background: #fff;
}

.empty--compact {
  padding: 28px 16px;
}

.empty__icon {
  display: grid;
  place-items: center;
  width: 56px;
  height: 56px;
  margin-bottom: 6px;
  border-radius: 16px;
  background: var(--teal-50);
  color: var(--teal-2);
}

.empty__title {
  font-family: var(--f-display);
  font-size: 18px;
  font-weight: 700;
  color: var(--ink);
}

.empty__text {
  max-width: 46ch;
  color: var(--muted);
  font-size: 14.5px;
}

.empty__actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 10px;
  margin-top: 10px;
}
</style>
