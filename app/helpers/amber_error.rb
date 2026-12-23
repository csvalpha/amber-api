module AmberError
  class NotMemberOfGroupError < StandardError
    # The relationship that holds the group, e.g. :group or :moderator_group
    attr_reader :relationship

    def initialize(relationship = :group)
      @relationship = relationship
      super("User is not a member of the #{relationship}")
    end
  end
end
