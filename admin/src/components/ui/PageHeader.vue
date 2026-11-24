<script setup lang="ts">
import type { RouteLocationRaw } from 'vue-router'
import AppIcon from './AppIcon.vue'

withDefaults(defineProps<{ title: string; sub?: string; back?: RouteLocationRaw; backLabel?: string }>(), {
  sub: undefined,
  back: undefined,
  backLabel: 'Назад',
})
</script>

<template>
  <header class="page-head">
    <div class="page-head__main">
      <RouterLink v-if="back" :to="back" class="page-head__back">
        <AppIcon name="arrow-left" :size="16" />{{ backLabel }}
      </RouterLink>
      <div class="page-head__title">
        <h1>{{ title }}</h1>
        <slot name="badge" />
      </div>
      <p v-if="sub || $slots.sub" class="page-head__sub"><slot name="sub">{{ sub }}</slot></p>
    </div>
    <div v-if="$slots.default" class="page-head__actions"><slot /></div>
  </header>
</template>

<style scoped>
.page-head {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 14px 20px;
  margin-bottom: 22px;
}

.page-head__main {
  min-width: 0;
  flex: 1 1 320px;
}

.page-head__back {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  margin-bottom: 10px;
  min-height: 32px;
  font-size: 14px;
  font-weight: 600;
  color: var(--muted);
  text-decoration: none;
}

.page-head__back:hover {
  color: var(--teal);
}

.page-head__title {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 10px 14px;
}

.page-head__title h1 {
  font-size: 28px;
  font-weight: 700;
  overflow-wrap: anywhere;
}

.page-head__sub {
  margin-top: 6px;
  max-width: 72ch;
  color: var(--muted);
}

.page-head__actions {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}

@media (max-width: 640px) {
  .page-head {
    margin-bottom: 16px;
  }

  .page-head__title h1 {
    font-size: 23px;
  }
}
</style>
