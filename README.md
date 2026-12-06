# Хамгаалалтын компанийн апп V3 · Render

`public/` хавтаст Flutter 3.50.2-оор бүтээсэн веб хувилбар байгаа. APK болон Flutter SDK нь Render дээр хэрэггүй.

1. Энэ хавтасны `public`, `render.yaml`, `README.md`-ийг GitHub репозиторийн үндсэн түвшинд байрлуулна.
2. [Render Dashboard](https://dashboard.render.com/) дээр **New → Static Site** сонгоод репозиторио холбоно.
3. **Build Command** талбарт `test -s public/index.html`, **Publish Directory** талбарт `public` оруулаад **Deploy Static Site** дарна. Blueprints ашигладаг бол энэ тохиргоог `render.yaml`-аас уншуулж болно.
4. Render-ийн өгсөн `https://…onrender.com/` хаягийг утсан дээр нээж шалгана. Нэвтрэх нэр `admin`, нууц үг `1234`.
5. Эх төслийг VS Code дээр нээнэ. Терминалд `flutter pub get` ажиллуулсны дараа `dart run tool/phone_qr.dart https://YOUR-SITE.onrender.com/` гэж оруулна. Жишээ хаягийг өөрийн бодит хаягаар солино. Үүссэн `.dart_tool/phone-qr.svg` зургийг үзүүлэн дээр ашиглана.

Ирц, ажилтан, ээлжийн өгөгдөл тухайн утасны браузерт хадгалагдана. Үзэгчид хоорондоо бүртгэл хуваалцахгүй. Нийтийн танилцуулгад жишээ мэдээлэл ашиглана.

[Render Static Sites-ийн заавар](https://render.com/docs/static-sites)
