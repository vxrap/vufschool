<script setup lang="ts">
withDefaults(defineProps<{ size?: number; label?: string }>(), { size: 18, label: undefined })
</script>

<template>
  <span class="spinner" :role="label ? 'status' : undefined" :style="{ width: `${size}px`, height: `${size}px` }">
    <span v-if="label" class="sr-only">{{ label }}</span>
  </span>
</template>

<style scoped>
.spinner {
  display: inline-block;
  flex: none;
  border-radius: 50%;
  border: 2.5px solid currentColor;
  border-right-color: transparent;
  opacity: 0.8;
  animation: spin 0.7s linear infinite;
}
</style>
