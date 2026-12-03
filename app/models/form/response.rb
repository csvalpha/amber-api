module Form
  class Response < ApplicationRecord
    include TimestampFlag

    has_paper_trail
    belongs_to :form
    counter_culture :form, column_name: :responses_count
    belongs_to :user
    has_many :open_question_answers, dependent: :destroy
    has_many :open_questions, through: :open_question_answers, source: :question
    has_many :closed_question_answers, dependent: :destroy
    has_many :closed_questions, through: :closed_question_answers, source: :question

    validates :user, uniqueness: { scope: :form, unless: -> { user_id == 0 } } # rubocop:disable Style/NumericPredicate
    validate :form_allows_responses?

    after_create :update_completed_status!
    before_destroy :destroyable?, unless: :deleted?

    timestamp_flag :completed

    def complete
      reload unless new_record? # reloading is necessary, to make sure all associations are fresh
      return false unless form

      (form.open_questions.required - open_questions).empty? &&
        (form.closed_questions.required - closed_questions).empty?
    end

    def update_completed_status!
      # A (soft) deleted response cannot be reloaded, which happens when its answers are destroyed
      # together with it, for example by the SoftDeleteCleanupJob or UserArchiveJob
      return false if destroyed? || deleted?

      tries ||= 3
      update(completed: complete)
    rescue ActiveRecord::StaleObjectError => e
      retry if (tries -= 1).positive?
      raise e
    end

    private

    def destroyable?
      throw(:abort) unless form_allows_responses?
    end

    def form_allows_responses?
      return true if form.try(:allows_responses?) || user_id&.zero?

      errors.add(:form, 'does not allow responses')
      false
    end
  end
end
