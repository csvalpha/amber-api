module Debit
  class TransactionPolicy < ApplicationPolicy
    class Scope < Scope
      def resolve
        if user_can_read?
          scope
        elsif user
          scope.transactions_for(user)
        end
      end
    end

    def index?
      user
    end

    def show?
      scope.exists?(id: record.id)
    end
  end
end
