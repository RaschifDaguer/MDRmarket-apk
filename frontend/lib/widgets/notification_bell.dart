import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';

class NotificationBell extends StatelessWidget {
  final Color color;
  const NotificationBell({super.key, this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Consumer<NotificationProvider>(
      builder: (_, notifP, __) => IconButton(
        icon: Badge(
          isLabelVisible: notifP.countNoLeidas > 0,
          label: Text('${notifP.countNoLeidas}', style: const TextStyle(fontSize: 10)),
          child: Icon(Icons.notifications_rounded, color: color),
        ),
        onPressed: () => _showPanel(context, notifP),
      ),
    );
  }

  void _showPanel(BuildContext context, NotificationProvider notifP) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(children: [
          const SizedBox(height: 12),
          Container(width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(children: [
              const Icon(Icons.notifications_rounded, color: Colors.deepPurple, size: 22),
              const SizedBox(width: 8),
              const Expanded(child: Text('Notificaciones',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
              if (notifP.countNoLeidas > 0)
                TextButton(
                  onPressed: () { notifP.marcarTodasLeidas(); Navigator.pop(context); },
                  child: const Text('Marcar leídas', style: TextStyle(fontSize: 12)),
                ),
            ]),
          ),
          const Divider(height: 10),
          Expanded(
            child: notifP.todas.isEmpty
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.notifications_off_outlined, size: 48, color: Colors.grey[300]),
                    const SizedBox(height: 10),
                    Text('Sin notificaciones', style: TextStyle(color: Colors.grey[500])),
                  ]))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: notifP.todas.length,
                    itemBuilder: (_, i) {
                      final n = notifP.todas[i];
                      return GestureDetector(
                        onTap: () => notifP.marcarLeida(n.id),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: n.leida ? Colors.white : n.color.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: n.leida ? null : Border.all(color: n.color.withValues(alpha: 0.2)),
                          ),
                          child: Row(children: [
                            Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                color: n.color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(n.icono, color: n.color, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(n.titulo, style: TextStyle(
                                  fontWeight: n.leida ? FontWeight.w500 : FontWeight.w700,
                                  fontSize: 13)),
                              Text(n.mensaje, style: TextStyle(
                                  color: Colors.grey[600], fontSize: 11),
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                            ])),
                            Text(n.fechaRelativa, style: TextStyle(
                                color: Colors.grey[400], fontSize: 9)),
                          ]),
                        ),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
