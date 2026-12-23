class ArticlePolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      if user_can_read?
        scope
      else
        scope.publicly_visible
      end
    end
  end

  def index?
    true
  end

  def show?
    super || scope.exists?(id: record.id)
  end

  def update?
    record.owners.include?(user) || super
  end
end
