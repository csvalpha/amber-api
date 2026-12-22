# Caps what a member pays on a Debit::Collection, the rest carries over to the next collection.
# Alpha may only upload a limited number of SEPA files per half year, so the treasurer picks the cap
# that uses the files as well as possible (see suggested_cap). The cap never exceeds MAX_USER_AMOUNT.
module CollectionCap
  extend ActiveSupport::Concern

  MAX_USER_AMOUNT = 200

  included do
    validates :max_user_amount, numericality: { greater_than: 0, less_than_or_equal_to: MAX_USER_AMOUNT }
    validate :max_user_amount_unchanged_when_finalized

    after_create :carry_in_previous_amounts
  end

  class_methods do
    # The cap_summary of finalized collections, for a list at once (like recorded_cap_summary)
    def recorded_cap_summaries(collections)
      ids = collections.map(&:id)
      charged = Debit::Transaction.where(collection_id: ids).group(:collection_id, :user_id)
                                  .order(:collection_id, :user_id).sum(:amount)
      carried_over = Debit::Transaction.carried_over.where(collection_id: ids).group(:collection_id).sum(:amount)
      ids.index_with do |id|
        amounts = charged.filter_map { |(collection_id, _user_id), amount| amount if collection_id == id }
        recorded_summary(amounts, carried_over.fetch(id, 0))
      end
    end

    def recorded_summary(user_amounts, carried_over_total)
      charged = user_amounts.select(&:positive?)
      { capped_total: charged.sum.to_d, carry_over_total: -carried_over_total.to_d,
        sepa_file_count: split_by_limit(charged, &:itself).size }
    end
  end

  # What is in the collection before declaration credits, the cap and carry-outs (the uploaded file plus
  # what was carried in from the previous collection)
  def import_total
    transactions.where(declaration_id: nil, carried_over_at: nil).sum(:amount)
  end

  # Totals for a cap, computed like finalize! and to_sepa do, so they match the SEPA download
  def cap_summary(cap = max_user_amount)
    return recorded_cap_summary if finalized?

    amounts = uncapped_user_amounts
    capped = capped_amounts(amounts, cap)
    { capped_total: capped.sum.to_d, carry_over_total: (amounts.sum - capped.sum).to_d,
      sepa_file_count: self.class.split_by_limit(capped, &:itself).size }
  end

  # The highest cap (at most max_user_amount) whose SEPA files fit in the given number of files.
  # Tries every euro from the top: at most MAX_USER_AMOUNT splits, simple and fast enough.
  def suggested_cap(files)
    amounts = uncapped_user_amounts
    candidates = [max_user_amount, *(max_user_amount.ceil - 1).downto(1).map(&:to_d)]
    candidates.find do |cap|
      self.class.split_by_limit(capped_amounts(amounts, cap), &:itself).size <= files
    end
  end

  private

  # What each member owes after declaration credits, ordered by user id like to_sepa. Carry-out lines of a
  # finalized collection are left out, so this is the same before and after finalizing.
  def uncapped_user_amounts
    totals = transactions.where(carried_over_at: nil).group(:user_id).order(:user_id).sum(:amount)
    pending_declaration_credits.each do |credit|
      user_id = credit[:declaration].user_id
      # A negative declaration can charge a member who has nothing else on this collection
      totals[user_id] = totals.fetch(user_id, 0) - credit[:amount]
    end
    totals.sort.map(&:last).select(&:positive?)
  end

  # What finalize! recorded: collections finalized before the cap existed have no carry-outs
  def recorded_cap_summary
    self.class.recorded_summary(transactions.group(:user_id).order(:user_id).sum(:amount).values,
                                transactions.carried_over.sum(:amount))
  end

  def capped_amounts(amounts, cap)
    amounts.map { |amount| [amount, cap].min }
  end

  # Called by finalize! after the declarations are settled: moves what a member owes above the cap out
  def carry_over_above_cap!
    transactions.group(:user_id).sum(:amount).each do |user_id, total|
      excess = total - max_user_amount
      next unless excess.positive?

      transactions.create!(user_id:, amount: -excess, carried_over: true,
                           description: 'Doorgeschoven naar volgende incasso')
    end
  end

  def carry_in_previous_amounts
    Debit::Transaction.awaiting_carry_over.find_each do |line|
      transactions.create!(user_id: line.user_id, amount: -line.amount, carried_over_from: line,
                           description: 'Niet geïncasseerd vorige incasso')
    end
  end

  # Read under a row lock, like finalize! takes one, so a finalize at the same time can not slip in between
  def max_user_amount_unchanged_when_finalized
    return unless max_user_amount_changed? && persisted?
    return if self.class.lock.where(id:).pick(:finalized_at).blank?

    errors.add(:max_user_amount, 'kan niet meer aangepast worden, de incasso is al definitief gemaakt')
  end
end
