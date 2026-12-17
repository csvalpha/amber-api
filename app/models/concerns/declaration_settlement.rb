# Settles approved declarations on a Debit::Collection. Until the collection is finalized the
# credits are only a preview on the current collection, so it can still be deleted and re-imported.
module DeclarationSettlement
  extend ActiveSupport::Concern

  included do
    scope :not_finalized, -> { where(finalized_at: nil) }
  end

  class_methods do
    # The collection approved declarations are (provisionally) settled on:
    # the most recent one that has not been finalized yet
    def current
      not_finalized.order(date: :desc, id: :desc).first
    end
  end

  def finalized?
    finalized_at.present?
  end

  def current?
    !finalized? && self.class.current == self
  end

  # A negative declaration (the member owes Alpha) is charged in full and adds to what that member owes.
  # A positive one is credited at most the amount the member owes on this collection, the rest carries over.
  def pending_declaration_credits
    return [] unless current?

    budgets = transactions.where(declaration_id: nil).group(:user_id).sum(:amount)
    charges, refunds = Declaration.settleable.order(:approved_at, :id).partition { |d| d.open_amount.negative? }
    charges.map { |charge| charge_credit(charge, budgets) } +
      refunds.filter_map { |refund| refund_credit(refund, budgets) }
  end

  # The row lock (which also reloads the record) makes a concurrent second finalize wait
  # and then see the committed finalized_at, so declarations are never settled twice.
  # requires_new makes it a savepoint, so the rollback also works inside an outer transaction.
  def finalize!
    with_lock(requires_new: true) do
      if finalized?
        errors.add(:finalized_at, 'incasso is al definitief gemaakt')
        return false
      end

      settle!
      raise ActiveRecord::Rollback unless sepa_valid?

      update!(finalized_at: Time.zone.now)
    end
    finalized?
  end

  private

  # Declarations first, so the cap (CollectionCap) applies to what members still owe after them
  def settle!
    settle_declarations!(pending_declaration_credits)
    carry_over_above_cap!
  end

  def charge_credit(declaration, budgets)
    budgets[declaration.user_id] = budgets.fetch(declaration.user_id, 0) - declaration.open_amount
    { declaration:, amount: declaration.open_amount }
  end

  def refund_credit(declaration, budgets)
    credit = [declaration.open_amount, budgets.fetch(declaration.user_id, 0)].min
    return unless credit.positive?

    budgets[declaration.user_id] -= credit
    { declaration:, amount: credit }
  end

  def settle_declarations!(credits)
    credits.each do |credit|
      declaration = credit[:declaration]
      # Reload under lock: it may have been paid manually or excluded since the credits were calculated
      declaration.lock!
      next unless declaration.settleable? && declaration.include_in_next_collection

      # Never more than is still open, on either side of zero
      amount = credit[:amount].clamp(*[0, declaration.open_amount].minmax)
      settle_declaration!(declaration, amount) if amount.nonzero?
    end
  end

  def settle_declaration!(declaration, amount)
    transactions.create!(user_id: declaration.user_id, declaration:, amount: -amount,
                         description: "Declaratie: #{declaration.description}")
    declaration.transactions.reset
    declaration.update!(status: declaration.open_amount.zero? ? :paid : :partially_paid)
  end

  # to_sepa adds errors and returns an empty list or nil for known problems,
  # but sepa_king raises ArgumentError on invalid transaction data (e.g. a malformed mandate)
  def sepa_valid?
    sepa_files = to_sepa
    errors.add(:sepa, 'bevat geen transacties') if sepa_files.blank? && errors.empty?
    errors.empty?
  rescue ArgumentError => e
    errors.add(:sepa, e.message)
    false
  end
end
