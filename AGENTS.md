# AI Dev Guide - AMBER API

## Env
Container: `development-environment-alpha-1`
Path in container: `~/amber-api`
Shell: Must use `/bin/bash -l` for PATH
CMD: `docker exec -it development-environment-alpha-1 /bin/bash -l -c "cd ~/amber-api && bundle exec <cmd>"`
Direct: Enter container, `cd ~/amber-api`, then run `bundle exec <cmd>`

## Rules
1. Follow existing patterns
2. Tests for everything (95%+ coverage)
3. Follow RuboCop or document exception with reason
4. Keep it simple: convention over configuration
5. Don't add gems unless they have real benefit (student-maintained, avoid bloat)

## RuboCop
Config: `.rubocop.yml`
Target: Rails 7.2, Ruby 3.3, NewCops: enable
Disabled: HttpPositionalArguments, HasManyOrHasOneDependent, InverseOf, LexicallyScopedActionFilter, RSpec/LeadingSubject, Documentation, FrozenStringLiteralComment, GuardClause
Modified: RSpec/NestedGroups Max:5, Style/ClassAndModuleChildren excludes v2 controllers/resources (compact `class V2::Debit::X` keeps `Debit::Collection` pointing at the model), Metrics/BlockLength excludes spec/**
Exceptions: Must explain why in .rubocop.yml comments

## Structure
The API is v2 (Graphiti, `/v2`). v1 (JSONAPI::Resources) has been removed.

OAuth (Doorkeeper) is not versioned: `/oauth/token`, `/oauth/authorize` etc., not `/v2/oauth`.

v2 (Graphiti, `/v2`):
Resources: `app/resources/v2/**/*_resource.rb` extends `V2::ApplicationResource < Graphiti::Resource`
Controllers: `app/controllers/v2/**/*_controller.rb` extends `V2::ApplicationController` (generic CRUD; add only custom actions)
Routes: plain `resources` in the `namespace :v2` block of `config/routes.rb`
Schema: `public/schema.json`, checked by `spec/resources/v2/schema_spec.rb`
Tests: `spec/requests/v2/<name>_controller/*_spec.rb` (shared examples in `spec/support/behaviors`), `spec/resources/v2/*_spec.rb` type: :graphiti_resource
Custom member actions: `app/controllers/concerns/*_actions.rb`

Outside v2: `IcalController` (`/ical/activities`, the calendar feed) and `CoffeeController` extend the plain `ApplicationController`; `V2::DailyVersesController` does too, it is not a JSON:API resource

Factories: `spec/factories/*.rb` use FactoryBot + Faker

## How v2 works
- Authorization: Pundit policies, unchanged. Index/show are authorized in `V2::ApplicationController`; which records are visible (including includes) comes from the policy scope in `V2::ApplicationResource#base_scope`; create/update/destroy are authorized in the resource, so sideposted records are too. A record outside the scope is a 404.
- Field rules: `readable:` / `writable:` guards per attribute (a method name; it gets the record when it takes one argument).
- Payloads: `V2::PayloadNormalization` turns ember-data linkage (`group: { data: {...} }`) into foreign keys (`group_id`), list linkage into `*_ids`, and drops attributes the user may not write. A relationship with a `method` is a sidepost and goes to Graphiti as is.
- Filters are opt-in (`filterable: true` or `filter :name`); foreign keys are filtered as `filter[group_id]`, not `filter[group]`.
- Pagination is on: 25 per page, at most 100. Ask totals with `stats[total]=count`. `paginate=false` is ignored.
- Closed by default: for a policy without a `Scope` of its own, v2 shows records only with the read permission (`V2::ApplicationResource#base_scope`), so includes never show what the user may not read. A policy that shows some records without it (your own) defines a `Scope`.
- Includes go through the scope of the included records, and Graphiti puts them in the association: a computed attribute that reads an association gets nil when that record is hidden. Load what it needs in `resolve` instead (see `publisher`).
- `V2::RequestGuards` refuses with a 400/409: an id in the body that is not the URL id, a malformed write body, null bytes. A link to a record that does not exist is a 404 (`V2::PayloadNormalization`).
- `V2::QueryGuards` refuses with a 400: query parameters of the wrong shape (`filter=5`, `sort[]=id`, lists), invalid pages, includes deeper than 2 (also on writes), sorts on a relationship (`form.respond_until`), an operator a custom filter does not define, a blank non-text filter. A blank text filter is left out.
- Computed attributes are loaded per page in `resolve`, not per record (`spec/requests/v2/query_counts_spec.rb`).

## Resource Template (v2)
```ruby
# app/resources/v2/model_resource.rb
class V2::ModelResource < V2::ApplicationResource
  attribute :attr1, :string
  attribute :attr2, :boolean, writable: :can_manage?   # guard: method name
  attribute :summary, :string, only: [:readable] do    # computed, read only
    @object.summary
  end
  attribute :group_id, :integer, only: %i[writable filterable] # set through the `group` relationship

  belongs_to :group
  belongs_to :author, resource: V2::UserResource
  has_many :items                                     # V2::ItemResource needs filter :model_id

  searchable :attr1                                   # filter[search]
  filter :active, :boolean do
    eq { |scope, value| value ? scope.active : scope }
  end

  sets_author                                         # author = current user on create
  requires_group_membership                           # only group members may use the group
  # requires_group_membership on_change: true         # ... checked only when the group changes
  # requires_own :response                            # only your own response (V2::WriteRules)

  def can_manage?
    current_user&.permission?(:update, Model)
  end
end
```

```ruby
# app/controllers/v2/models_controller.rb
class V2::ModelsController < V2::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[index show] # only when public
end
```

## Test Template (v2)
Request specs reuse the shared examples; send writes as a hash, they are posted as JSON:API.
```ruby
# spec/requests/v2/models_controller/index_spec.rb
require 'rails_helper'

describe V2::ModelsController do
  describe 'GET /models', version: 2 do
    let(:records) { create_list(:model, 3) }
    let(:record_url) { '/v2/models' }
    let(:record_permission) { 'model.read' }

    subject(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[attr1]
  end
end
```

```ruby
# spec/resources/v2/model_resource_spec.rb
require 'rails_helper'

RSpec.describe V2::ModelResource, type: :graphiti_resource do
  let(:current_user) { create(:user, user_permission_list: %w[model.read]) }

  describe 'filter active' do
    let!(:active) { create(:model, active: true) }

    before do
      create(:model, active: false)
      params[:filter] = { active: true }
    end

    it { expect(records).to contain_exactly(active) }
  end
end
```

## Factory Template
```ruby
# spec/factories/models.rb
FactoryBot.define do
  factory :model do
    user
    attr1 { Faker::Lorem.word }
    attr2 { [true, false].sample }
  end
end
```

## Test What
Resources (v2): readable/writable guards per role, filters, sorts, relationships (`spec/resources/v2/relationships_spec.rb` covers every resource), write hooks
Models: validations, associations, scopes, methods, callbacks
Controllers: auth, Pundit policies, response codes, response body, error handling

## Commands
Test all: `bundle exec rspec`
Test file: `bundle exec rspec spec/path/to/file_spec.rb`
Test line: `bundle exec rspec spec/path/to/file_spec.rb:12`
RuboCop: `bundle exec rubocop`
RuboCop fix: `bundle exec rubocop -a`
v2 schema: `bundle exec rails graphiti:schema:generate` (after changing a v2 resource; commit `public/schema.json`)
v2 audit: `bundle exec rails graphiti:audit` (checks every relationship)
Guard: `bundle exec guard`
DB: `bundle exec rails db:migrate`, `bundle exec rails g migration Name`

## Docker Commands
Enter: `docker exec -it development-environment-alpha-1 /bin/bash -l` then `cd ~/amber-api`
Start: `cd "C:/Users/jorai/Programeren/1. Alpha/1. Development/amber-api" && docker-compose -f docker-compose.development.yml up -d api`
Stop: `docker-compose -f docker-compose.development.yml down`
Logs: `docker logs development-environment-alpha-1`

## Pitfalls
- Don't use `docker exec ... bundle exec ...` directly (PATH + working dir issues)
- Don't skip tests
- Don't ignore RuboCop
- Don't use hash rockets `{:key => val}` except in excluded dirs
- Don't over-engineer
- Don't use `_context` param if unused (keep it for consistency)
- Do use existing patterns from ApplicationResource for permissions
- Don't authorize in v2 controllers beyond index/show: use the policy scope and the resource (so sideposts are covered)
- Don't add a readable v2 attribute that is not public without a `readable:` guard
- Don't forget the foreign key filter on the child when adding a v2 `has_many` (the audit and relationships spec catch it)
- Don't compute an attribute with a query per record: load it for the page in `resolve`
- Don't add Kaminari or graphiti_spec_helpers: v2 paginates with limit/offset, and the spec helpers do not support Graphiti 2
