require 'rails_helper'

# A list costs the same number of queries for 2 records as for 12: computed attributes are loaded
# for the whole page at once, not per record (no N+1 queries)
describe 'V2 query counts per list', version: 2 do
  include_context 'when authenticated'

  def query_count(url)
    count = 0
    counter = lambda do |_name, _start, _finish, _id, payload|
      count += 1 unless payload[:cached] || %w[SCHEMA TRANSACTION].include?(payload[:name])
    end
    ActiveSupport::Notifications.subscribed(counter, 'sql.active_record') { get(url) }
    expect(last_response).to have_http_status(:ok)
    count
  end

  # The query count of the list with 2 records and with 12
  def query_counts(url, &)
    yield(2)
    with_two = query_count(url)
    yield(10)
    [with_two, query_count(url)]
  end

  let(:user) { create(:user, user_permission_list: permissions) }

  # Threads with a post each, half of them read by the user
  def create_threads(amount)
    create_list(:thread, amount).each_with_index do |thread, index|
      post = create(:post, thread:)
      Forum::ReadThread.create!(thread:, user:, post:) if index.even?
    end
  end

  # Forms with a response each, half of them also answered by the user
  def create_forms(amount)
    create_list(:form, amount).each_with_index do |form, index|
      create(:response, form:, user:) if index.even?
      create(:response, form:)
    end
  end

  # Declarations, half of them (partly) paid on a collection
  def create_declarations(amount)
    create_list(:declaration, amount).each_with_index do |declaration, index|
      create(:transaction, declaration:, user: declaration.user, amount: -1) if index.even?
    end
  end

  def create_finalized_collections(amount)
    create_list(:collection, amount).each do |collection|
      create(:transaction, collection:)
      collection.update_columns(finalized_at: Time.zone.now) # rubocop:disable Rails/SkipsModelValidations
    end
  end

  context 'with articles, with and without a group' do
    let(:permissions) { %w[article.read] }

    it 'does not query per article' do
      counts = query_counts('/v2/articles') do |amount|
        create_list(:article, amount / 2)
        create_list(:article, amount / 2, group: nil)
      end
      expect(counts.uniq.size).to eq(1)
    end
  end

  context 'with vacancies' do
    let(:permissions) { %w[vacancy.read] }

    it 'does not query per vacancy' do
      expect(query_counts('/v2/vacancies') { |amount| create_list(:vacancy, amount) }.uniq.size).to eq(1)
    end
  end

  context 'with room adverts' do
    let(:permissions) { %w[room_advert.read] }

    it 'does not query per advert' do
      expect(query_counts('/v2/room_adverts') { |amount| create_list(:room_advert, amount) }.uniq.size).to eq(1)
    end
  end

  context 'with forum threads, read and unread' do
    let(:permissions) { %w[forum/thread.read] }

    it 'does not query per thread' do
      expect(query_counts('/v2/forum/threads') { |amount| create_threads(amount) }.uniq.size).to eq(1)
    end
  end

  context 'with forms, answered and not' do
    let(:permissions) { %w[form/form.read] }

    it 'does not query per form' do
      expect(query_counts('/v2/form/forms') { |amount| create_forms(amount) }.uniq.size).to eq(1)
    end
  end

  context 'with collections, as the treasurer' do
    let(:permissions) { %w[debit/collection.read debit/collection.update debit/transaction.read] }

    it 'does not query per finalized collection' do
      counts = query_counts('/v2/debit/collections') { |amount| create_finalized_collections(amount) }
      expect(counts.uniq.size).to eq(1)
    end
  end

  context 'with users, as someone who reads transactions' do
    let(:permissions) { %w[user.read debit/transaction.read] }

    it 'does not query per user' do
      expect(query_counts('/v2/users') { |amount| create_list(:user, amount) }.uniq.size).to eq(1)
    end
  end

  context 'with declarations, paid and not' do
    let(:permissions) { %w[declaration.read] }

    it 'does not query per declaration' do
      expect(query_counts('/v2/declarations') { |amount| create_declarations(amount) }.uniq.size).to eq(1)
    end
  end
end
