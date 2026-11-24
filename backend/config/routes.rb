Rails.application.routes.draw do
  # Публичный сайт
  root "home#show"
  get "privacy", to: "legal_pages#show", defaults: { slug: "privacy" }, as: :privacy
  get "offer", to: "legal_pages#show", defaults: { slug: "offer" }, as: :offer
  get "robots.txt", to: "seo#robots", format: false
  get "sitemap.xml", to: "seo#sitemap", format: false

  namespace :api, defaults: { format: :json } do
    resources :leads, only: :create

    namespace :admin do
      resource :session, only: %i[show create destroy]
      resource :dashboard, only: :show, controller: "dashboard"
      resources :leads, only: %i[index show update destroy] do
        get :export, on: :collection, defaults: { format: :csv }
        resources :notes, only: :create
      end
      resources :teachers do
        patch :reorder, on: :collection
        resource :photo, only: %i[create destroy], controller: "teacher_photos"
      end
      resources :subjects do
        patch :reorder, on: :collection
      end
      resources :reviews, only: %i[index create update destroy] do
        patch :reorder, on: :collection
      end
      resources :faq_items, only: %i[index create update destroy] do
        patch :reorder, on: :collection
      end
      resources :pages, only: %i[index show update], param: :slug
      resource :settings, only: %i[show update] do
        post :test_notification
      end
      resources :users, only: %i[index create update destroy]
      resource :profile, only: %i[show update]
    end
  end

  # Админка (Vue SPA): все пути /admin/* отдают оболочку приложения, маршруты разбирает клиент.
  get "admin", to: "admin_spa#show", as: :admin_root
  get "admin/*path", to: "admin_spa#show", format: false, constraints: ->(req) { !req.path.start_with?("/admin/assets/") }

  get "up" => "rails/health#show", as: :rails_health_check
end
