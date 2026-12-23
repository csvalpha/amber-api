require 'rails_helper'

# Requests the v2 API refuses instead of answering wrongly (V2::RequestGuards)
describe 'V2 request guards', :aggregate_failures, version: 2 do
  include_context 'when authenticated' do
    let(:user) do
      create(:user, user_permission_list: %w[article.read article.update activity.read user.read declaration.read])
    end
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

    it 'refuses an id of null' do
      put("/v2/articles/#{article.id}", data: { id: nil, type: 'articles', attributes: { title: 'Changed' } })
      expect(last_response).to have_http_status(:conflict)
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

    it 'refuses relationship data that is not a record' do
      post('/v2/articles',
           data: { type: 'articles', attributes: { title: 'x' }, relationships: { group: { data: 'x' } } })
      expect(last_response).to have_http_status(:bad_request)
    end
  end

  describe 'a link to a record that does not exist' do
    let(:article) { create(:article, author: user) }

    it 'is not found, like v1' do
      put("/v2/articles/#{article.id}", data: { id: article.id, type: 'articles',
                                                relationships: { group: { data: { id: '999999', type: 'groups' } } } })
      expect(last_response).to have_http_status(:not_found)
      expect(article.reload.group_id).not_to eq(999_999)
    end

    context 'when the user may not write the link, like the deleted author of a vacancy' do
      let(:user) { create(:user, user_permission_list: %w[vacancy.update]) }
      let(:vacancy) { create(:vacancy) }
      let(:relationships) { { author: { data: { id: vacancy.author_id, type: 'users' } } } }

      before { vacancy.author.update_columns(deleted_at: Time.zone.now) } # rubocop:disable Rails/SkipsModelValidations

      it 'ignores the link and saves the rest' do
        put("/v2/vacancies/#{vacancy.id}",
            data: { id: vacancy.id, type: 'vacancies', attributes: { title: 'Changed' }, relationships: })
        expect(last_response).to have_http_status(:ok)
        expect(vacancy.reload.title).to eq('Changed')
      end
    end
  end

  describe 'query parameters of the wrong shape' do
    %w[filter=5 stats=5 fields=5 sort[]=id include[group][articles]= filter[search][]=a].each do |query|
      it "refuses #{query}" do
        get("/v2/articles?#{query}")
        expect(last_response).to have_http_status(:bad_request)
      end
    end

    it 'refuses an unknown stat' do
      get('/v2/articles?stats[total]=foo')
      expect(last_response).to have_http_status(:bad_request)
    end
  end

  describe 'pages' do
    before { create_list(:article, 3) }

    it 'ignores paginate=false' do
      get('/v2/articles?paginate=false&page[size]=2')
      expect(last_json['data'].size).to eq(2)
    end

    %w[page[number]=0 page[number]=-1 page[size]=-5 page[number]=99999999999 page=5 page[size]=x page[after]=abc
       page[offset]=99999999999999999999 page[offset]=-1 page[groups.size]=-5].each do |query|
      it "refuses #{query}" do
        get("/v2/articles?#{query}")
        expect(last_response).to have_http_status(:bad_request)
      end
    end

    it 'accepts a valid page' do
      get('/v2/articles?page[number]=2&page[size]=2')
      expect(last_json['data'].size).to eq(1)
    end

    it 'accepts an offset' do
      get('/v2/articles?page[offset]=2&page[size]=2')
      expect(last_json['data'].size).to eq(1)
    end
  end

  describe 'includes' do
    it 'refuses an include more than two relationships deep' do
      get('/v2/activities?include=form.responses.open_question_answers')
      expect(last_response).to have_http_status(:bad_request)
      expect(error_detail).to include('at most 2')
    end

    it 'refuses a too deep include on a write too' do
      article = create(:article, author: user)
      put("/v2/articles/#{article.id}?include=group.articles.group",
          data: { id: article.id, type: 'articles', attributes: { title: 'Changed' } })
      expect(last_response).to have_http_status(:bad_request)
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

    it 'refuses filter[me][eq] without a value' do
      get('/v2/users?filter[me][eq]=')
      expect(error_detail).to eq('filter[me] needs a value')
    end

    it 'leaves out an empty search operator' do
      create_list(:article, 2)
      get('/v2/articles?filter[search][eq]=')
      expect(last_json['data'].size).to eq(2)
    end

    it 'leaves out an empty search' do
      create_list(:article, 2)
      get('/v2/articles?filter[search]=')
      expect(last_json['data'].size).to eq(2)
    end
  end

  describe 'an operator a filter does not define' do
    it 'refuses it instead of querying a column that does not exist' do
      get('/v2/declarations?filter[fiscal_year][not_eq]=2025')
      expect(last_response).to have_http_status(:bad_request)
      expect(error_detail).to eq('filter[fiscal_year] does not support not_eq')
    end

    it 'accepts the operator it defines' do
      get('/v2/declarations?filter[fiscal_year][eq]=2025')
      expect(last_response).to have_http_status(:ok)
    end

    it 'accepts any operator of a filter on a column' do
      get('/v2/users?filter[id][not_eq]=1')
      expect(last_response).to have_http_status(:ok)
    end
  end

  describe 'a null byte' do
    it 'refuses it' do
      get('/v2/articles?filter[search]=a%00b')
      expect(last_response).to have_http_status(:bad_request)
    end
  end
end
