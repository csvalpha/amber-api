require 'rails_helper'

# public/schema.json describes the v2 API (resources, attributes, filters, relationships) for amber-ui.
# After changing a resource, run `bundle exec rails graphiti:schema:generate` and commit the schema.
# This fails when the schema is outdated, or when a change would break clients (e.g. a removed attribute).
RSpec.describe 'V2 schema' do # rubocop:disable RSpec/DescribeClass
  before do
    Rails.autoloaders.main.eager_load_dir(Rails.root.join('app', 'resources', 'v2'))
    Graphiti.setup!
  end

  it 'is committed, up to date and backwards compatible' do
    check = Graphiti::Schema.check
    expect(check.ok?).to be(true), check.message
  end
end
