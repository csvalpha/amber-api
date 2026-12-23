class VacancyPolicy < ApplicationPolicy
  def update?
    record.owners.include?(user) || super
  end
end
