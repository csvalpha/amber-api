Rails.application.routes.draw do
  # OAuth is not part of an API version: a token works on every version
  use_doorkeeper

  # Old location, for OAuth apps that have not moved yet (Sofia); removed together with v1
  scope 'v1', as: 'v1' do
    use_doorkeeper
  end

  scope '/rails/action_mailbox', module: 'action_mailbox/ingresses' do
    post '/improvmx/inbound_emails' => 'improvmx/inbound_emails#create',
         as: :rails_improvmx_inbound_emails
  end

  namespace :v1 do
    jsonapi_resources :activities do
      jsonapi_relationships
    end
    jsonapi_resources :alumni_contributions
    jsonapi_resources :articles
    jsonapi_resources :article_comments
    jsonapi_resources :declarations do
      jsonapi_relationships
      member do
        post :approve
        post :reject
        post :mark_manually_paid
        post :book
        get :receipt
        get :pdf
      end
    end
    jsonapi_resources :groups do
      jsonapi_relationships
      member do
        get :export
        get :declarations
      end
    end
    jsonapi_resources :mail_aliases
    jsonapi_resources :memberships
    jsonapi_resources :permissions, only: %i[index show]
    jsonapi_resources :photo_albums do
      jsonapi_relationships
      member do
        post :dropzone
        get :zip
      end
    end
    jsonapi_resources :photo_comments
    jsonapi_resources :photo_tags
    jsonapi_resources :photos, only: %i[index show destroy]
    jsonapi_resources :polls
    jsonapi_resources :room_adverts
    jsonapi_resources :static_pages
    jsonapi_resources :stored_mails, only: %i[index show destroy] do
      jsonapi_relationships
      member do
        post :accept
        post :reject
      end
    end
    resources :daily_verses, only: [:index]
    jsonapi_resources :users, only: %i[index show create update] do
      jsonapi_relationships
      collection do
        post :reset_password
        post :batch_import
      end
      member do
        post :activate_account
        post :archive
        post :resend_activation_mail
        post :generate_otp_secret
        post :activate_otp
      end
    end
    get 'users/me/nextcloud', to: 'users#nextcloud'

    jsonapi_resources :vacancies

    namespace :debit do
      jsonapi_resources :collections do
        jsonapi_relationships
        member do
          get :sepa
          get :suggested_cap
          post :finalize
        end
      end
      jsonapi_resources :transactions
      jsonapi_resources :mandates, only: %i[index show create update]
    end

    namespace :form do
      jsonapi_resources :closed_questions
      jsonapi_resources :closed_question_answers
      jsonapi_resources :closed_question_options
      jsonapi_resources :forms
      jsonapi_resources :responses
      jsonapi_resources :open_questions
      jsonapi_resources :open_question_answers
    end

    namespace :forum do
      jsonapi_resources :categories
      jsonapi_resources :posts
      jsonapi_resources :threads do
        jsonapi_relationships
        member do
          post :mark_read
        end
      end
    end
  end

  # Graphiti API, see app/resources/v2. Relationships are read through filters and includes
  # (/v2/memberships?filter[user_id]=1, /v2/users/1?include=memberships), so there are no relationship routes.
  namespace :v2 do
    resources :activities
    resources :alumni_contributions
    resources :articles
    resources :article_comments
    resources :declarations do
      member do
        post :approve
        post :reject
        post :mark_manually_paid
        post :book
        get :receipt
        get :pdf
      end
    end
    resources :groups do
      member do
        get :export
        get :declarations
      end
    end
    resources :mail_aliases
    resources :memberships
    resources :permissions, only: %i[index show]
    resources :photo_albums do
      member do
        post :dropzone
        get :zip
      end
    end
    resources :photo_comments
    resources :photo_tags
    resources :photos, only: %i[index show destroy]
    resources :polls
    resources :room_adverts
    resources :static_pages
    resources :stored_mails, only: %i[index show destroy] do
      member do
        post :accept
        post :reject
      end
    end
    get 'users/me/nextcloud', to: 'users#nextcloud'
    resources :users, only: %i[index show create update] do
      collection do
        post :reset_password
        post :batch_import
      end
      member do
        post :activate_account
        post :archive
        post :resend_activation_mail
        post :generate_otp_secret
        post :activate_otp
      end
    end
    resources :vacancies

    namespace :debit do
      resources :collections do
        member do
          get :sepa
          get :suggested_cap
          post :finalize
        end
      end
      resources :transactions
      resources :mandates, only: %i[index show create update]
    end

    namespace :form do
      resources :closed_questions
      resources :closed_question_answers
      resources :closed_question_options
      resources :forms
      resources :responses
      resources :open_questions
      resources :open_question_answers
    end

    namespace :forum do
      resources :categories
      resources :posts
      resources :threads do
        member do
          post :mark_read
        end
      end
    end
  end
  get 'v2/daily_verses', to: 'v1/daily_verses#index'

  get 'coffee', to: 'coffee#index'
  get 'ical/activities', to: 'v1/activities#ical'

  require 'sidekiq/web'
  require 'sidekiq-scheduler/web'

  # See https://github.com/mperham/sidekiq/wiki/Monitoring#rails-http-basic-auth-from-routes
  require_relative '../lib/auth_constraint'
  constraints ->(request) { AuthConstraint.sidekiq?(request) } do
    mount Sidekiq::Web, at: '/sidekiq'
  end
end
