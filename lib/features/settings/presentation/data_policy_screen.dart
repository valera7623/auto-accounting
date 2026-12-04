import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_info.dart';

class DataPolicyScreen extends StatelessWidget {
  const DataPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Политика данных')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Актуально на $privacyPolicyUpdated',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          for (final section in dataPolicySections) ...[
            Text(section.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(section.body, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
          ],
          Text('Контакт', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          const SelectableText(privacyContactEmail),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => _open(privacyPolicyUrl),
            child: const Text('Открыть в браузере'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => _open(
              'mailto:$privacyContactEmail?subject=${Uri.encodeComponent('Вопрос по данным «Авто-учёт»')}',
            ),
            child: const Text('Написать по вопросам данных'),
          ),
        ],
      ),
    );
  }

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class DataPolicySection {
  const DataPolicySection(this.title, this.body);

  final String title;
  final String body;
}

const dataPolicySections = <DataPolicySection>[
  DataPolicySection(
    'Кто обрабатывает данные',
    'Приложение «Авто-учёт», пакет ru.autouchet.auto_accounting. Своего сервера и аккаунта нет. По вопросам обработки данных напишите на valera7623@gmail.com.',
  ),
  DataPolicySection(
    'Какие данные обрабатываются',
    'На телефоне хранятся автомобили: марка, модель, год, госномер, пробег и фото. Там же записи обслуживания, расходы, напоминания, чеки, тема оформления и выбор километров или миль. Напоминания показываются самим телефоном, токен для пуш-уведомлений не создаётся. Firebase Analytics получает события использования приложения: открытие, версию, модель телефона и язык. Содержимое карточек, суммы и фото в аналитику не отправляются. Рекламный идентификатор не собирается.',
  ),
  DataPolicySection(
    'Зачем нужны разрешения',
    'Камера нужна, чтобы сфотографировать автомобиль или чек. Снимок выбирается вами, камера сама не включается. Уведомления нужны для напоминания по дате или пробегу. После перезагрузки телефона приложение восстанавливает уже созданные напоминания. Вибрация используется только для такого уведомления.',
  ),
  DataPolicySection(
    'Передача третьим лицам',
    'Рекламных сервисов нет. События использования уходят в Google Firebase Analytics. Карточки автомобилей, суммы, фото и резервные копии остаются на устройстве, пока вы сами не отправите JSON, CSV или ZIP через меню «Поделиться». Страница политики открывается в браузере. Автоматическое резервное копирование данных приложения средствами Android отключено.',
  ),
  DataPolicySection(
    'Срок хранения и удаление',
    'Автомобиль удаляется в приложении вместе с его обслуживанием, расходами, напоминаниями и фотографиями. Удаление приложения стирает локальную базу и снимки с телефона. Отдельного аккаунта на сервере нет, поэтому запрашивать его удаление не нужно.',
  ),
  DataPolicySection(
    'Ограничение',
    'Приложение ведёт личный учёт. Оно не заменяет автосервис и не является юридической или финансовой консультацией. Средний расход топлива считается по внесённым вами заправкам и может отличаться от фактического.',
  ),
];
