import '../../../../core/failures.dart';
import '../entities/announcement.dart';
import '../repositories/announcement_repository.dart';

class GetAnnouncementDetail {
  const GetAnnouncementDetail(this._repository);
  final AnnouncementRepository _repository;

  Future<({Announcement? announcement, Failure? failure})> call(String id) {
    if (id.trim().isEmpty) {
      return Future.value((
        announcement: null,
        failure: const LocalFailure('ID pengumuman tidak boleh kosong'),
      ));
    }
    return _repository.getAnnouncementDetail(id);
  }
}
