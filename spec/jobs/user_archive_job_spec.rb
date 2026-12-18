require 'rails_helper'

RSpec.describe UserArchiveJob do
  describe '#perform' do
    let(:archive_user) { create(:user, id: 0) }
    let(:user) { create(:user) }

    subject(:job) { described_class.perform_now(user.id) }

    describe 'keep entities are migrated to archive user' do
      before do
        create(:article_comment, author: user)
        create(:photo_comment, author: user)
        create(:article, author: user)
        create(:activity, author: user)
        create(:photo_tag, author: user)
        create(:photo, uploader: user)
        create(:photo_album, author: user)
        create(:poll, author: user)
        create(:response, user:)
        create(:form, author: user)
        create(:post, author: user)
        create(:thread, author: user)
        create(:collection, author: user)
      end

      it { expect { job }.to change { ArticleComment.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { PhotoComment.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Article.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Activity.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { PhotoTag.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Photo.last.uploader }.from(user).to(archive_user) }
      it { expect { job }.to change { PhotoAlbum.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Poll.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Form::Response.last.user }.from(user).to(archive_user) }
      it { expect { job }.to change { Form::Form.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Forum::Post.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Forum::Thread.last.author }.from(user).to(archive_user) }
      it { expect { job }.to change { Debit::Collection.last.author }.from(user).to(archive_user) }
    end

    describe 'timestamps used for sorting are kept' do
      let(:updated_at) { 1.month.ago.change(usec: 0) }
      let(:activity) { create(:activity, :with_form, author: user) }
      let(:form) { activity.form }
      let(:response) { create(:response, user:) }
      let(:thread) { create(:thread) }
      let(:photo) { create(:photo) }

      before do
        archive_user
        create(:post, author: user, thread:)
        create(:photo_tag, photo:, tagged_user: user)
        [activity, form, response, response.form, thread, thread.category, photo].each do |record|
          record.update_columns(updated_at:) # rubocop:disable Rails/SkipsModelValidations
        end
      end

      it { expect { job }.not_to(change { activity.reload.updated_at }) }
      it { expect { job }.not_to(change { form.reload.updated_at }) }
      it { expect { job }.not_to(change { response.reload.updated_at }) }
      it { expect { job }.not_to(change { response.form.reload.updated_at }) }
      it { expect { job }.not_to(change { thread.reload.updated_at }) }
      it { expect { job }.not_to(change { thread.category.reload.updated_at }) }
      it { expect { job }.not_to(change { photo.reload.updated_at }) }
    end

    describe 'invalid keep entities' do
      let(:article) { create(:article, author: user) }

      before do
        archive_user
        article.update_columns(title: '') # rubocop:disable Rails/SkipsModelValidations
      end

      it { expect { job }.not_to raise_error }
      it { expect { job }.to change { article.reload.author_id }.from(user.id).to(0) }
      it { expect { job }.to change { User.exists?(user.id) }.from(true).to(false) }

      it do
        allow(Sentry).to receive(:capture_exception)
        job
        expect(Sentry).to have_received(:capture_exception)
          .with(an_instance_of(ActiveRecord::RecordInvalid), extra: { model: 'Article', id: article.id })
      end
    end

    describe 'activities with form responses' do
      let(:activity) { create(:activity, :with_form, author: user) }

      before do
        archive_user
        create(:response, form: activity.form)
        allow(Sentry).to receive(:capture_exception)
      end

      it { expect { job }.to change { activity.reload.author_id }.from(user.id).to(0) }

      it do
        job
        expect(Sentry).not_to have_received(:capture_exception)
      end
    end

    describe 'other entities are destroyed' do
      before do
        create(:mandate, user:)
        create(:transaction, user:)
        create(:mail_alias, user:)
        create(:membership, user:)
        create(:permissions_users, user:)
        create(:photo_tag, tagged_user: user)
      end

      it { expect { job }.to change(Debit::Mandate, :count).by(-1) }
      it { expect { job }.to change(Debit::Transaction, :count).by(-1) }
      it { expect { job }.to change(MailAlias, :count).by(-1) }
      it { expect { job }.to change(Membership, :count).by(-1) }
      it { expect { job }.to change(PermissionsUsers, :count).by(-1) }
      it { expect { job }.to change(PhotoTag, :count).by(-1) }
      it { expect { job }.to change { User.exists?(user.id) }.from(true).to(false) }
    end

    describe 'soft-deleted keep entities are destroyed' do
      let(:response) { create(:response, user:) }
      let(:comment) { create(:article_comment, author: user) }

      before do
        archive_user
        response.destroy
        comment.destroy
      end

      it { expect { job }.to change { User.exists?(user.id) }.from(true).to(false) }
      it { expect { job }.to change { Form::Response.with_deleted.exists?(response.id) }.from(true).to(false) }
      it { expect { job }.to change { ArticleComment.with_deleted.exists?(comment.id) }.from(true).to(false) }

      context 'when the form of the response is soft-deleted' do
        before { response.form.destroy }

        it { expect { job }.to change { Form::Response.with_deleted.exists?(response.id) }.from(true).to(false) }
      end

      context 'when the form of the response is closed' do
        before { response.form.update!(respond_from: 2.weeks.ago, respond_until: 1.week.ago) }

        it { expect { job }.to change { Form::Response.with_deleted.exists?(response.id) }.from(true).to(false) }
      end
    end

    describe 'soft-deleted other entities are destroyed' do
      let(:post) { create(:post) }

      before do
        archive_user
        [create(:mandate, user:),
         create(:transaction, user:),
         create(:mail_alias, user:),
         create(:membership, user:),
         create(:permissions_users, user:),
         create(:photo_tag, tagged_user: user),
         create(:declaration, user:),
         Forum::ReadThread.create!(user:, thread: post.thread, post:)].each(&:destroy)
      end

      it { expect { job }.to change { User.exists?(user.id) }.from(true).to(false) }

      [Debit::Mandate, Debit::Transaction, MailAlias,
       Membership, PermissionsUsers, PhotoTag, Declaration, Forum::ReadThread].each do |model|
        it { expect { job }.to change { model.only_deleted.count }.by(-1) }
      end
    end
  end
end
