require 'rails_helper'

# An include shows only what the user may read on its own (the policy scope of the included records),
# not everything related to a record the user may read. v1 refused such an include with a 403.
describe 'V2 includes', :aggregate_failures, version: 2 do
  def included_types
    last_json.fetch('included', []).pluck('type').uniq
  end

  describe 'without login' do
    let(:activity) { create(:activity, :public, :with_form) }
    let(:article) { create(:article, :public) }

    before do
      create(:open_question_answer, question: create(:open_question, form: activity.form))
      create(:mail_alias, :with_group, group: article.group)
      create(:membership, group: article.group)
      create(:groups_permissions, group: article.group)
    end

    it 'does not include the form and its responses of a public activity' do
      get("/v2/activities/#{activity.id}?include=form.responses")
      expect(last_response).to have_http_status(:ok)
      expect(included_types).to be_empty
    end

    it 'does not include the group of a public article, or its aliases, memberships and permissions' do
      get("/v2/articles?filter[id]=#{article.id}&include=group.mail_aliases,group.memberships,group.permissions")
      expect(last_response).to have_http_status(:ok)
      expect(last_ids).to eq([article.id])
      expect(included_types).to be_empty
    end
  end

  describe 'as a member without permissions' do
    include_context 'when authenticated'

    let(:other) { create(:user, user_permission_list: ['activity.read']) }

    before do
      create(:mail_alias, user: other)
      create(:membership, user: other)
    end

    it 'does not include the aliases, permissions and memberships of someone else' do
      get("/v2/users/#{other.id}?include=mail_aliases,permissions,memberships,user_permissions")
      expect(last_response).to have_http_status(:ok)
      expect(included_types).to be_empty
    end

    context 'with your own records' do
      before do
        create(:mail_alias, user:)
        create(:membership, user:)
        user.user_permissions << create(:permission, name: 'poll.read')
      end

      it 'includes your own aliases, permissions and memberships' do
        get("/v2/users/#{user.id}?include=mail_aliases,permissions,memberships")
        expect(included_types).to contain_exactly('mail_aliases', 'permissions', 'memberships')
      end
    end
  end
end
