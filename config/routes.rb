Rails.application.routes.draw do
  # Standalone engine root. In the host app, the app keeps its own root route.
  root "superadmin#index"
  get "superadmin" => "superadmin#index", as: :superadmin_dashboard
  post "superadmin/set_override" => "superadmin#set_override", as: :superadmin_set_override
  post "flowtree_dashboard/role" => "flowtree_dashboard#set_role", as: :flowtree_dashboard_role
  post "flowtree_dashboard/domain" => "flowtree_dashboard#set_domain", as: :flowtree_dashboard_domain

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  resources :domains, only: [:index]

  resources :creator_worlds, except: [:destroy] do
    member do
      get :profile
    end
    resources :domains, except: [:index]
    resources :nodes, except: [:show] do
      member do
        patch :move
        get :tree
      end
    end
  end

  resources :nodes, only: [:show]

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
