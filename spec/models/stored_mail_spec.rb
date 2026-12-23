require 'rails_helper'

RSpec.describe StoredMail do
  describe '#valid' do
    subject(:stored_mail) { build_stubbed(:stored_mail) }

    describe '#valid' do
      it { expect(stored_mail).to be_valid }

      context 'when without a inbound email' do
        subject(:stored_mail) { build_stubbed(:stored_mail, inbound_email: nil) }

        it { expect(stored_mail).not_to be_valid }
      end

      context 'when without a mail alias' do
        subject(:stored_mail) { build_stubbed(:stored_mail, mail_alias: nil) }

        it { expect(stored_mail).not_to be_valid }
      end
    end
  end

  describe '#plain_body' do
    let(:mail_options) { { from: 'sender@example.com', to: 'alias@test.csvalpha.nl', subject: 'Hi' } }

    def stored_mail_with(&)
      build_stubbed(:stored_mail, inbound_email: create_inbound_email_from_mail(**mail_options, &))
    end

    it 'is the text part of a multipart mail' do
      mail = stored_mail_with do
        text_part { body 'Plain text' }
        html_part { body '<p>HTML</p>' }
      end
      expect(mail.plain_body).to eq('Plain text')
    end

    it 'is the HTML part when there is no text part' do
      mail = stored_mail_with { html_part { body '<p>HTML</p>' } }
      expect(mail.plain_body).to eq('<p>HTML</p>')
    end

    it 'is the body of a mail of one part' do
      mail = stored_mail_with { body 'Only text' }
      expect(mail.plain_body).to eq('Only text')
    end

    it 'reads a UTF-8 mail as UTF-8' do
      mail = stored_mail_with { text_part { body 'héllo' }.charset = 'UTF-8' }
      expect(mail.plain_body).to eq('héllo')
    end

    it 'reads a Latin-1 mail with its charset' do
      mail = stored_mail_with do
        content_type 'text/plain; charset=ISO-8859-1'
        body 'héllo'.encode('ISO-8859-1')
      end
      expect(mail.plain_body).to eq('héllo')
    end

    it 'is empty for a mail of only attachments' do
      mail = stored_mail_with { add_file filename: 'list.csv', content: "name\nJan\n" }
      expect(mail.plain_body).to eq('')
    end
  end

  describe '#stored_mails_moderated_by_user' do
    let(:user) { create(:user) }
    let(:group) { create(:group, users: [user]) }
    let(:moderated_mail_alias) do
      create(:mail_alias, :with_group,
             moderation_type: :moderated, moderator_group: group)
    end

    before do
      create(:stored_mail, mail_alias: moderated_mail_alias)
      create(:stored_mail, mail_alias: moderated_mail_alias)
      create(:stored_mail)
    end

    it { expect(described_class.stored_mails_moderated_by_user(user).count).to eq 2 }

    it do
      expect(described_class.count - described_class.stored_mails_moderated_by_user(user).count)
        .to eq 1
    end
  end
end
