require 'rails_helper'

# Requests the v2 API refuses instead of answering wrongly (V2::RequestGuards)
describe 'V2 request guards', :aggregate_failures, version: 2 do
  include_context 'when authenticated' do
    let(:user) { create(:user, user_permission_list: %w[article.read article.update activity.read user.read]) }
  end

  def error_detail
    last_json['errors'].first['detail']
  end

  describe 'an id in the body that is not the id in the URL' do
    let(:article) { create(:article) }
    let(:other_article) { create(:article, title: 'Unchanged') }

    it 'refuses the update and changes neither record' do
      put("/v2/articles/#{article.id}",
          data: { id: other_article.id, type: 'articles', attributes: { title: 'Changed' } })
      expect(last_response).to have_http_status(:conflict)
      expect(other_article.reload.title).to eq('Unchanged')
      expect(article.reload.title).not_to eq('Changed')
    end

    it 'allows the same id' do
      put("/v2/articles/#{article.id}", data: { id: article.id, type: 'articles', attributes: { title: 'Changed' } })
      expect(last_response).to have_http_status(:ok)
    end
  end

  describe 'changing a password with the old password of another user' do
    let(:attacker_password) { Faker::Internet.password(min_length: 12) }
    let(:attacker) { create(:user, password: attacker_password) }
    let(:new_password) { Faker::Internet.password(min_length: 12) }

    it 'refuses it and keeps the password of the logged in user' do
      put("/v2/users/#{attacker.id}", data: { id: user.id, type: 'users',
                                              attributes: { password: new_password, old_password: attacker_password } })
      expect(last_response).to have_http_status(:conflict)
      expect(user.reload.authenticate(new_password)).to be(false)
    end
  end

  describe 'a write body that is not a JSON:API object' do
    it 'refuses data that is a list' do
      post('/v2/articles', data: [1, 2])
      expect(last_response).to have_http_status(:bad_request)
    end

    it 'refuses a relationship that is not an object' do
      post('/v2/articles', data: { type: 'articles', attributes: { title: 'x' }, relationships: { group: 'x' } })
      expect(last_response).to have_http_status(:bad_request)
    end
  end

  describe 'pages' do
    before { create_list(:article, 3) }

    it 'ignores paginate=false' do
      get('/v2/articles?paginate=false&page[size]=2')
      expect(last_json['data'].size).to eq(2)
    end

    %w[page[number]=0 page[number]=-1 page[size]=-5 page[number]=99999999999 page=5 page[size]=x].each do |query|
      it "refuses #{query}" do
        get("/v2/articles?#{query}")
        expect(last_response).to have_http_status(:bad_request)
      end
    end

    it 'accepts a valid page' do
      get('/v2/articles?page[number]=2&page[size]=2')
      expect(last_json['data'].size).to eq(1)
    end
  end

  describe 'includes' do
    it 'refuses an include more than two relationships deep' do
      get('/v2/activities?include=form.responses.open_question_answers')
      expect(last_response).to have_http_status(:bad_request)
      expect(error_detail).to include('at most 2')
    end

    it 'accepts an include two relationships deep' do
      get('/v2/activities?include=form.responses')
      expect(last_response).to have_http_status(:ok)
    end
  end

  describe 'a sort on a relationship' do
    it 'refuses it and names the attribute to use' do
      get('/v2/activities?sort=form.respond_until')
      expect(last_response).to have_http_status(:bad_request)
      expect(error_detail).to include('form_respond_until')
    end
  end

  describe 'blank filters' do
    it 'refuses filter[me] without a value' do
      get('/v2/users?filter[me]&include=active_groups')
      expect(last_response).to have_http_status(:bad_request)
      expect(error_detail).to eq('filter[me] needs a value')
    end

    it 'leaves out an empty search' do
      create_list(:article, 2)
      get('/v2/articles?filter[search]=')
      expect(last_json['data'].size).to eq(2)
    end
  end

  describe 'a null byte' do
    it 'refuses it' do
      get('/v2/articles?filter[search]=a%00b')
      expect(last_response).to have_http_status(:bad_request)
    end
  end
end
