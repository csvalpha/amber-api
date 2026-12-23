require 'icalendar/tzinfo'

# The calendar feed members subscribe to. Calendar apps can not log in, so the link carries a secret key.
class IcalController < ApplicationController
  def activities # rubocop:disable Metrics/AbcSize, Metrics/MethodLength, Metrics/PerceivedComplexity, Metrics/CyclomaticComplexity
    return head :unauthorized unless authenticate_user_by_ical_secret_key

    stored_categories = @user.ical_categories

    requested_categories = params[:categories]&.split(',')

    permitted_categories = []

    if stored_categories.empty? && requested_categories.present?
      # this logic is only to store preferences on first use. this makes it so the end user doesn't notice the change
      new_categories_to_store = requested_categories & Activity.categories
      @user.update(ical_categories: new_categories_to_store)
      permitted_categories = new_categories_to_store
    else
      permitted_categories = stored_categories & Activity.categories
    end
    permitted_categories = Activity.categories if permitted_categories.empty?

    activities_for_ical(permitted_categories).each do |act|
      calendar.add_event(act.to_ical)
    end

    if ical_add_birthdays?(requested_categories)
      users_for_ical.each do |user|
        user_ical = user.to_ical
        calendar.add_event(user_ical) if user_ical
      end
    end

    render plain: calendar.to_ical, content_type: 'text/calendar'
  end

  private

  def calendar
    @calendar ||= begin
      calendar = Icalendar::Calendar.new
      tz = TZInfo::Timezone.get(Rails.application.config.time_zone)
      timezone = tz.ical_timezone(Time.zone.now)
      calendar.add_timezone(timezone)
      calendar.x_wr_calname = 'Alpha'
      calendar
    end
  end

  def activities_for_ical(categories)
    Activity.where(category: categories)
            .where(start_time: (3.months.ago..1.year.from_now))
  end

  def users_for_ical
    User.active_users_for_group(Group.find_by(name: 'Leden'))
        .where.not(birthday: nil)
  end

  def authenticate_user_by_ical_secret_key
    @user = User.activated.login_enabled.find_by(id: params[:user_id],
                                                 ical_secret_key: params[:key])
    return false unless @user

    @user.permission?(:read, Activity)
  end

  def ical_add_birthdays?(requested_categories)
    return false unless @user.permission?(:read, User)

    requested_categories.nil? || requested_categories.include?('birthdays')
  end
end
