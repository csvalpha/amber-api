require 'rails_helper'

describe V2::MailAliasesController do
  describe 'DELETE /mail_aliases/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:mail_alias, :with_group) }
      let(:record_url) { "/v2/mail_aliases/#{record.id}" }
      let(:record_permission) { 'mail_alias.destroy' }
    end
  end
end
