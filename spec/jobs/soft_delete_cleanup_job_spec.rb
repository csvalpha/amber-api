require 'rails_helper'

RSpec.describe SoftDeleteCleanupJob do
  describe '#perform' do
    subject(:job) { described_class.perform_now }

    let(:record) { create(:activity) }
    let(:destroyed_record) { create(:activity, deleted_at: 1.day.ago) }
    let(:old_record) { create(:activity, deleted_at: 2.years.ago) }

    before do
      record
      destroyed_record
      old_record
    end

    it { expect { job }.not_to change(Activity, :count) }
    it { expect { job }.to change(Activity.with_deleted, :count).by(-1) }

    context 'with an old soft-deleted form response with answers' do
      let(:open_question) { create(:open_question) }
      let(:response) { create(:response, form: open_question.form) }
      let(:answer) { create(:open_question_answer, response:, question: open_question) }

      before do
        answer
        response.reload.destroy
        Form::Response.with_deleted.find(response.id).update_columns(deleted_at: 3.years.ago) # rubocop:disable Rails/SkipsModelValidations
        Form::OpenQuestionAnswer.with_deleted.find(answer.id).update_columns(deleted_at: 3.years.ago) # rubocop:disable Rails/SkipsModelValidations
      end

      it { expect { job }.not_to raise_error }

      it do
        job
        expect(Form::Response.with_deleted.exists?(response.id)).to be false
      end
    end

    context 'with an old soft-deleted permission that is still linked to a group and user' do
      let(:permission) { create(:permission, deleted_at: 3.years.ago) }
      let(:groups_permission) { create(:groups_permissions, permission:) }
      let(:permissions_user) { PermissionsUsers.create!(user: create(:user), permission:) }

      before do
        groups_permission
        permissions_user
      end

      it { expect { job }.not_to raise_error }

      it do
        job
        expect(Permission.with_deleted.exists?(permission.id)).to be false
      end

      it do
        job
        expect(GroupsPermissions.with_deleted.exists?(groups_permission.id)).to be false
      end

      it do
        job
        expect(PermissionsUsers.with_deleted.exists?(permissions_user.id)).to be false
      end
    end

    context 'when a record cannot be removed because it is still referenced' do
      let(:error) { ActiveRecord::InvalidForeignKey.new('still referenced') }
      let(:other_old_record) { create(:activity, deleted_at: 3.years.ago) }

      before do
        other_old_record
        allow(Sentry).to receive(:capture_exception)
        allow(HealthCheckJob).to receive(:perform_now)
        allow_any_instance_of(Activity).to receive(:really_destroy!).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
          raise error if method.receiver.id == old_record.id

          method.call(*args)
        end
      end

      it { expect { job }.not_to raise_error }

      it do
        job
        expect(Activity.with_deleted.exists?(other_old_record.id)).to be false
      end

      it do
        job
        expect(Sentry).to have_received(:capture_exception).with(error, extra: { model: 'Activity', id: old_record.id })
      end

      it do
        job
        expect(HealthCheckJob).to have_received(:perform_now).with(:soft_delete_cleanup)
      end
    end

    [ActiveRecord::StaleObjectError, ActiveRecord::RecordNotFound].each do |error_class|
      context "when a record was already changed or removed earlier in the run (#{error_class})" do
        let(:other_old_record) { create(:activity, deleted_at: 3.years.ago) }

        before do
          other_old_record
          allow(Sentry).to receive(:capture_exception)
          allow_any_instance_of(Activity).to receive(:really_destroy!).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
            raise error_class if method.receiver.id == old_record.id

            method.call(*args)
          end
        end

        it { expect { job }.not_to raise_error }

        it do
          job
          expect(Activity.with_deleted.exists?(other_old_record.id)).to be false
        end

        it do
          job
          expect(Sentry).not_to have_received(:capture_exception)
        end
      end
    end
  end
end
