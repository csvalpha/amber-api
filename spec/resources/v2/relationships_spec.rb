require 'rails_helper'

# Every v2 resource can be read with all its relationships included and rendered, with a link per
# relationship. This catches a relationship pointing to the wrong resource or missing the filter
# its link (and include) needs.
RSpec.describe 'V2 resource relationships', type: :graphiti_resource do # rubocop:disable RSpec/DescribeClass
  def self.resources
    paths = Rails.root.glob('app/resources/v2/**/*_resource.rb')
    resources = paths.map do |path|
      path.relative_path_from(Rails.root.join('app', 'resources')).to_s.delete_suffix('.rb').camelize.constantize
    end
    resources.reject(&:abstract_class?)
  end

  let(:current_user) do
    actions = %w[read update]
    permissions = self.class.resources.flat_map do |resource|
      actions.map { |action| "#{resource.model.name.underscore}.#{action}" }
    end
    create(:user, user_permission_list: permissions)
  end

  before { Bullet.enable = false }
  after { Bullet.enable = true }

  resources.each do |resource|
    describe resource.name do
      let(:factory) { resource.model.name.demodulize.underscore.to_sym }
      # The permissions of current_user already exist (and permission names are unique)
      let(:record) { resource.model == Permission ? Permission.first : create(factory) }
      let(:includes) { resource.sideloads.keys.join(',') }
      let(:document) do
        JSON.parse(resource.all(filter: { id: record.id.to_s }, include: includes).to_jsonapi)
      end

      it 'renders the record with every relationship included' do
        expect(document['data'].pluck('id')).to eq([record.id.to_s])
      end

      it 'links every relationship' do
        relationships = document['data'].first.fetch('relationships', {})
        expect(relationships.keys).to match_array(resource.sideloads.keys.map(&:to_s))
      end
    end
  end
end
