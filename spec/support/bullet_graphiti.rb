# Graphiti loads an include (sideload) in one query and sets the association target itself, which
# Bullet does not see, so it reports an N+1 that does not happen. Tell Bullet the association is loaded.
# Real N+1 queries, e.g. in a computed attribute, are still reported.
module BulletGraphitiSideloads
  def associate(parent, child, association_name, association_type)
    super.tap { Bullet::Detector::NPlusOneQuery.add_inversed_object(parent, association_name) }
  end

  # Also called with no children, e.g. for a parent whose belongs_to foreign key is nil
  def associate_all(parent, children, association_name, association_type)
    super.tap { Bullet::Detector::NPlusOneQuery.add_inversed_object(parent, association_name) }
  end
end

Graphiti::Adapters::ActiveRecord.prepend(BulletGraphitiSideloads)
