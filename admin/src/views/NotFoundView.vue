<script setup lang="ts">
import AppButton from '@/components/ui/AppButton.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
</script>

<template>
  <div class="page page--narrow">
    <EmptyState icon="search" title="Такой страницы нет" text="Возможно, ссылка устарела или в адресе опечатка.">
      <AppButton :to="{ name: 'dashboard' }" variant="sun" icon="arrow-left">На сводку</AppButton>
      <AppButton :to="{ name: 'leads' }" variant="ghost">Заявки</AppButton>
    </EmptyState>
  </div>
</template>
