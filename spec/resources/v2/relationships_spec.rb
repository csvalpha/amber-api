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

  # An include shows only records the user may see on their own (show?), also when the user may
  # read the record they are included in. The user here may only read that one resource.
  describe 'includes of a user who may only read the resource itself' do
    let(:resources_by_type) { self.class.resources.index_by { |resource| resource.type.to_s } }

    resources.each do |resource|
      describe resource.name do
        let(:current_user) { create(:user, user_permission_list: ["#{resource.model.name.underscore}.read"]) }
        let(:factory) { resource.model.name.demodulize.underscore.to_sym }
        let(:record) { resource.model == Permission ? Permission.first : create(factory) }
        let(:includes) { resource.sideloads.keys.join(',') }
        let(:included) do
          document = JSON.parse(resource.all(filter: { id: record.id.to_s }, include: includes).to_jsonapi)
          document.fetch('included', [])
        end

        it 'includes only records the user may read' do
          hidden = included.reject do |item|
            included_record = resources_by_type.fetch(item['type']).model.find(item['id'])
            Pundit.policy!(current_user, included_record).show?
          end
          expect(hidden.map { |item| "#{item['type']}/#{item['id']}" }).to be_empty
        end
      end
    end
  end
end
