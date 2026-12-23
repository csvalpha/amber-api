Rails.application.routes.draw do
  # OAuth is not part of an API version: a token works on every version
  use_doorkeeper

  scope '/rails/action_mailbox', module: 'action_mailbox/ingresses' do
    post '/improvmx/inbound_emails' => 'improvmx/inbound_emails#create',
         as: :rails_improvmx_inbound_emails
  end

  # Graphiti API, see app/resources/v2. Relationships are read through filters and includes
  # (/v2/memberships?filter[user_id]=1, /v2/users/1?include=memberships), so there are no relationship routes.
  namespace :v2 do
    resources :activities
    resources :alumni_contributions
    resources :articles
    resources :article_comments
    resources :daily_verses, only: :index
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

  get 'coffee', to: 'coffee#index'
  get 'ical/activities', to: 'ical#activities'

  require 'sidekiq/web'
  require 'sidekiq-scheduler/web'

  # See https://github.com/mperham/sidekiq/wiki/Monitoring#rails-http-basic-auth-from-routes
  require_relative '../lib/auth_constraint'
  constraints ->(request) { AuthConstraint.sidekiq?(request) } do
    mount Sidekiq::Web, at: '/sidekiq'
  end
end
