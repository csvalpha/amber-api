module Form
  class ClosedQuestionAnswerPolicy < ApplicationPolicy
    def destroy?
      owner? || super
    end

    def create_with_option?(_response)
      true
    end

    def replace_option?(_response)
      true
    end

    def create_with_response?(response)
      own_response?(response)
    end

    def replace_response?(response)
      own_response?(response)
    end

    private

    def owner?
      record.response.user == user
    end

    # An answer goes on your own response, unless you may update all answers. Without a response
    # the answer is invalid (422).
    def own_response?(response)
      response.nil? || response.user == user || user&.permission?(:update, record)
    end
  end
end
