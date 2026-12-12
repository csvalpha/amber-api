class V1::StoredMailsController < V1::ApplicationController
  include StoredMailActions

  private

  def limit_error
    render json: {
      errors: [{
        title: 'Already sent a moderated email today',
        detail: 'Already sent a moderated email today, try again tomorrow',
        code: '100',
        status: 422
      }]
    }, status: :unprocessable_entity
  end
end
