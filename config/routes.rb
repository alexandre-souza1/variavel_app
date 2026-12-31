Rails.application.routes.draw do
  resource :checklist_tracking_setting, path: "ocorrencias-checklist/configuracoes", only: %i[edit update]
  resources :checklist_historical_employees, path: 'ocorrencias-checklist/ex-colaboradores', only: %i[new create]
  resources :checklist_occurrences, path: "ocorrencias-checklist", only: :index do
    post :identify, on: :collection
    get :details, on: :collection
    patch :exclude, on: :member
  end
  resources :tasks, only: [] do
    resources :checklist_occurrences, only: :create do
      patch :cancel, on: :member
    end
  end
  resources :automation_rules, path: "automacoes", except: :destroy do
    get :replicate, on: :collection, path: "replicar"
    post :create_replicas, on: :collection, path: "replicar"
    post :execute, on: :member, path: "executar"
    patch :toggle, on: :member, path: "ativacao"
  end
  resource :ai_assistant, path: "assistente-ia", only: %i[show create destroy] do
    resources :actions, path: "acoes", controller: "ai_assistant_actions", only: [] do
      post :confirm, on: :member, path: "confirmar"
      post :cancel, on: :member, path: "cancelar"
    end
  end
  resource :pcd, controller: :pcds, only: %i[show update] do
    post :preview_routing, path: 'importar'
  end
  resource :time_off_schedule, path: 'escala-folgas', only: :show do
    patch :update_coverage
    post :preview_routing, path: 'cobertura/importar'
    post :assign_group, path: 'grupos'
    patch :ignore_suggestion, path: 'sugestoes/ignorar'
    patch :revise_membership, path: 'grupos/corrigir-vigencia'
    patch :delete_membership, path: 'grupos/excluir-vigencia'
    patch :update_day, path: 'dia'
    patch :update_rotation, path: 'rodizio'
    post :create_vacation, path: 'ferias'
    patch :cancel_vacation, path: 'ferias/cancelar'
  end
  resources :employees, path: 'rh/colaboradores', only: %i[index new create show edit update] do
    member do
      post :assign_group
      patch :revise_membership
      delete :delete_role
      post :revise_role
      post :change_role
      post :close_period
      post :recalculate_closing
      get :link_record
      post :link_record
      post :revise_closing
      patch :retire
      patch :reactivate
    end
  end
  resources :people_cycle_feedbacks, only: %i[index create], path: "rh/ciclo-de-gente"
  get 'labels/create'
  get 'fuel_consumptions/index'
  get 'fuel_consumptions/new'
  get 'fuel_consumptions/create'
  get 'checklist_items/create'
  get 'checklist_items/destroy'
  get 'checklist_templates/index'
  get 'checklist_templates/new'
  get 'checklist_templates/create'
  get 'checklist_templates/show'
  get 'dashboard/placas_por_setor', to: 'dashboards#placas_por_setor', as: 'placas_por_setor'
  get "dashboard/az", to: "az_dashboards#show", as: :dashboard_az
  get 'dashboard/mapas', to: 'dashboards#mapas', as: 'dashboard_mapas'
  get 'dashboard', to: 'dashboards#index', as: 'dashboard'
  get "minhas-tarefas", to: "mechanic_tasks#index", as: :mechanic_tasks
  mount ActionCable.server => '/cable'

  resources :az_ajudantes do
    collection do
      get :import
      post :import_csv
      delete :destroy_all
    end
  end
  get 'az_consultas/index'
  get 'az_consultas/new'
  get 'az_consultas/show'
  get 'az_consultas/import', to: 'az_consultas#import_form', as: :az_consultas_import
  post 'az_consultas/import', to: 'az_consultas#import', as: :import_az_consultas
  delete 'az_consultas/import/:id', to: 'az_consultas#destroy_import', as: :destroy_az_consultas_import

  namespace :admin do
    get 'users/index'
    get 'users/edit'
    get 'users/update'
    resource :ai_setting, only: %i[edit update], path: "configuracoes-ia"
    resources :android_releases, only: %i[index create update], path: "atualizacoes-android"
    resources :color_themes, except: :show, path: "temas" do
      post :generate, on: :collection, path: "gerar-com-ia"
    end
  end

  devise_for :users
  get 'drivers/index'
  get 'drivers/new'
  get 'drivers/edit'
  get 'drivers/show'
  resources :drivers
  get 'consultas/new'
  get 'consultas/show'
  get "mapas/show_todos", to: "mapas#show_todos", as: :mapas_todos
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html
  root "common#home"
  get 'variaveis', to: 'common#home', defaults: { force_home: 'true' }, as: :variaveis
  get "consulta", to: "consultas#show"
  get "az_consulta", to: "az_consultas#show"
  get "chat-variaveis", to: "public_variable_chat#index", as: :public_variable_chat
  post "chat-variaveis/identificar", to: "public_variable_chat#identify", as: :identify_public_variable_chat
  post "chat-variaveis/mensagem", to: "public_variable_chat#message", as: :message_public_variable_chat
  delete "chat-variaveis/sessao", to: "public_variable_chat#logout", as: :logout_public_variable_chat

  resources :downloads do
    member do
      get :open
      get :qr_code
    end
  end

  resources :notifications, only: :destroy do
    patch :preferences, on: :collection
    patch :read, on: :member
    delete :destroy_all, on: :collection
  end

  resources :daily_summaries, path: "resumos-do-dia", only: :show

  namespace :mobile do
    get "app_update", to: "android_releases#show", as: :app_update
    get "android_release", to: "android_releases#latest", as: :latest_android_release, defaults: { format: :json }
    resources :android_releases, only: [] do
      get :apk, on: :member
    end
    resource :push_device, only: %i[create destroy], controller: :push_devices
    get "notifications/:id", to: "push_devices#open", as: :notification
  end

  resources :checklists do
    patch :autosave, on: :collection

    collection do
      get :historic
    end

    member do
      get :download_photos
      get :export_excel
      post :restart
    end
  end
  resources :fuel_consumptions, only: [:index, :new, :create]

  resources :checklist_templates do
    resources :checklist_items, only: [:new, :create, :edit, :update, :destroy]
  end

  resources :stress_tests, only: [:index] do
    collection do
      get :import, action: :import_page
      post :import
      get :imports
    end

    member do
      get :import_details
    end
  end

  resources :routine_templates do
    resource :generator,
            only: %i[new create],
            controller: :routine_generators


    resources :routine_categories do
      resources :routine_indicators do
        resources :routine_indicator_targets,
                  except: :show
      end
    end
  end

  resources :routines, only: %i[index show destroy] do
    resources :indicator_labels, only: :update, controller: :routine_indicator_labels
    collection do
      get :archived
    end

    member do
      patch :close
      patch :archive
      patch :reopen
    end

    resource :generator,
             only: %i[edit update],
             controller: :routine_generators

    resources :activities,
              only: :index,
              controller: :routine_activities
  end
  resources :routine_values, only: :update do
    resource :indicator_assignees, only: :update, controller: :routine_indicator_assignees
    resources :routine_comments,
              only: %i[index create destroy]
  end

  resources :autonomies do
    collection do
      get :dashboard
      get :check_registration
      get :plates
      get :export_csv
    end
  end

  resources :task_imports, only: [:new, :create]

  resource :fleet_availability_email_setting,
           only: %i[edit update],
           path: "fleet_availabilities/email_setting"
  resource :fleet_availability_setting,
           only: %i[edit update],
           path: "fleet_availabilities/setting"

  resources :fleet_availabilities do
    member do
      get :tread_inspection
      patch :restore_standard_layout
      patch :lock
      patch :unlock
    end

    resources :fleet_availability_items,
              only: [:update]
  end
  resources :fleet_dimensionings, except: :show do
    get :copy_previous_month, on: :collection
    get :copy_previous_half, on: :collection
  end

  resources :action_plans do
    get :archived, on: :collection
    patch :archive, on: :member
    patch :unarchive, on: :member
    resource :gerot_generator, only: %i[new create], controller: :routine_generators
    resource :gerot_template, only: %i[new create show edit update], controller: :action_plan_routine_templates do
      resource :indicator_copy, only: %i[new create], controller: :action_plan_indicator_copies
    end
    resources :gerots, only: %i[new create], controller: :action_plan_routines
    get :export_excel, on: :member
    post :toggle_hidden, on: :member
    patch :inbox_preference, on: :member
    patch :sort_buckets, on: :member
    patch :assign_open_tasks, on: :member
    resources :labels, only: :destroy
    resources :meeting_minutes, only: [:index, :new, :create, :show] do
      post :create_tasks, on: :member
      post :retry_generation, on: :member
      get :audio, on: :member
      patch :update_content, on: :member
      patch :update_collaborator, on: :member
      patch :update_participants, on: :member
      post :import_participants, on: :member
    end

    resources :buckets do
      member do
        get :done_tasks
        get :open_tasks
      end

      resources :tasks do
        member do
          patch :toggle_complete
        end

        resources :comments, only: [:create]
        resource :tasklist, only: [:create, :destroy]

        # 👇 ADICIONE ESTA LINHA
        resources :tasklist_items, only: [:create, :update]
      end
    end
  end

  resources :labels, only: [:create]

  get "inbox", to: "inboxes#show", as: :inbox
  resources :tasks, only: [:create, :show, :update] do
    patch :move, on: :member
    patch :toggle_complete, on: :member
    resources :comments, only: :create
    resource :tasklist, only: [:create, :destroy, :update]
    resources :tasklist_items, only: [:create, :update]
  end

  resources :common do
    collection do
      get :home
      get :padroes
    end
  end

  resources :rotogramas, only: :index
  resource :patio, controller: "parking_layouts", only: [:show, :update]

  get "pneus", to: "tire_inspections#redirect_to_schedule", as: :tire_dashboard
  get "pneus/afericoes", to: "tire_inspections#schedule", as: :tire_schedule
  get "pneus/calibragem", to: "tire_inspections#pressure", as: :tire_pressure
  resources :tire_inspections, only: :index, path: "pneus/divergencias"

  resources :plates do
    collection { post :import }
    member do
      patch :retire
      patch :reactivate
    end
  end

  resources :mapas do
    collection do
      delete :bulk_delete
      post :import
      get :import_progress
      delete :destroy_all
    end
  end

  resources :az_mapas do
    collection do
      get :import, action: :import_form
      post :import
      delete :destroy_all
    end
  end

  resources :wms_tasks do
    collection do
      delete :delete_all
      get 'new_import'
      post 'import'
    end
  end

  # Rota custom para API
  get 'suppliers/search_cnpj', to: 'suppliers#search_cnpj'

  # CRUD completo normal
  resources :suppliers

  resources :budget_categories

  resources :invoices do
    post :scan_upload, on: :collection
    post :import_abastecimento, on: :collection
    get :import_abastecimento_status, on: :collection
    collection do
      get :dashboard
      post :dashboard_insights
    end

    member do
      get :download_document
    end
  end

  resource :invoice_email_import_setting,
           only: %i[edit update],
           path: "configuracoes-importacao-invoices"

  namespace :admin do
    resources :users, only: [:index, :edit, :update, :destroy, :new, :create]
    resources :cost_centers
    resources :budget_categories do
      get :expenses, on: :member
    end
    resources :invoice_goals, except: :show
  end

   resources :operators do
    collection do
      get :import
      post :import_csv
      delete :destroy_all
    end
   end

  resources :drivers do
    collection do
      get :import
      post :import_csv
      delete :destroy_all
    end
  end

  resources :ajudantes do
    collection do
      get :import
      post :import_csv
      delete :destroy_all
    end
  end

  resources :parametro_calculos do
    collection do
      get :import
      post :import_csv
    end
  end

  resources :remuneration_periods do
    member do
      get :compare
      get :export_csv
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  get "/500", to: "errors#internal_server_error", as: :internal_server_error
  get "/error-logs/:id", to: "errors#download", as: :error_log

  # Defines the root path route ("/")
  # root "posts#index"
end
