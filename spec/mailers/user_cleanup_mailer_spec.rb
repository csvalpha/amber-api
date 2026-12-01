require 'rails_helper'

RSpec.describe UserCleanupMailer do
  def body_text(mail)
    Nokogiri::HTML(mail.body.decoded).text.squish
  end

  describe '#cleanup_email' do
    let(:will_archive_users) { [] }
    let(:archived_users) { [] }
    let(:mail) { described_class.cleanup_email(will_archive_users, archived_users) }

    context 'when with one will archive and one archived user' do
      let(:will_archive_users) { build_list(:user, 1) }
      let(:archived_users) { build_list(:user, 1) }

      it { expect(body_text(mail)).to include 'De volgende gebruiker zijn meer dan 18 maanden' }
      it { expect(body_text(mail)).to include 'Er is 1 gebruiker gearchiveerd.' }
    end

    context 'when with multiple will archive and archived users' do
      let(:will_archive_users) { build_list(:user, 2) }
      let(:archived_users) { build_list(:user, 3) }

      it { expect(mail.subject).to eq '[Belangrijk!] 2 Alpha accounts staan op het punt gearchiveerd te worden' }
      it { expect(body_text(mail)).to include 'De volgende gebruikers zijn meer dan 18 maanden' }
      it { expect(body_text(mail)).to include 'Zorg dat u deze gebruikers binnen een maand' }
      it { expect(body_text(mail)).to include will_archive_users.last.full_name }
      it { expect(body_text(mail)).to include 'Er zijn 3 gebruikers gearchiveerd.' }
    end

    context 'when with only archived users' do
      let(:archived_users) { build_list(:user, 2) }

      it { expect(mail.subject).to eq 'Er zijn gebruikers gearchiveerd!' }
      it { expect(body_text(mail)).to include 'Er zijn 2 gebruikers gearchiveerd.' }
    end
  end
end
