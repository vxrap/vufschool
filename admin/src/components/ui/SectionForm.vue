<script setup lang="ts">
import AppButton from './AppButton.vue'

// Раздел настроек: своя форма и своя кнопка «Сохранить» (PATCH только полей раздела).
withDefaults(
  defineProps<{
    title: string
    sub?: string
    dirty: boolean
    saving: boolean
    saveLabel?: string
    id?: string
  }>(),
  { sub: undefined, saveLabel: 'Сохранить раздел', id: undefined },
)

defineEmits<{ save: []; discard: [] }>()
</script>

<template>
  <form :id="id" class="card section" :class="{ 'is-dirty': dirty }" @submit.prevent="$emit('save')">
    <div class="card__head">
      <div>
        <h2 class="card__title">{{ title }}</h2>
        <p v-if="sub || $slots.sub" class="card__sub"><slot name="sub">{{ sub }}</slot></p>
      </div>
      <span v-if="dirty" class="badge badge--sun">не сохранено</span>
    </div>
    <div class="stack">
      <slot />
    </div>
    <div class="card__foot">
      <slot name="foot" />
      <AppButton v-if="dirty" variant="quiet" :disabled="saving" @click="$emit('discard')">Отменить</AppButton>
      <AppButton type="submit" variant="sun" icon="check" :loading="saving" :disabled="!dirty">{{ saveLabel }}</AppButton>
    </div>
  </form>
</template>

<style scoped>
.section {
  scroll-margin-top: calc(var(--topbar-h) + 16px);
}

.section.is-dirty {
  border-color: #f0d77a;
  box-shadow: 0 0 0 3px rgba(255, 213, 74, 0.18);
}
</style>
