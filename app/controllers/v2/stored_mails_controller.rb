class V2::StoredMailsController < V2::ApplicationController
  include StoredMailActions

  private

  def limit_error
    render_error(status: :unprocessable_entity, title: 'Already sent a moderated email today',
                 detail: 'Already sent a moderated email today, try again tomorrow')
  end
end
