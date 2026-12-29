/// متنی که باید در جمله‌ی راست‌به‌چپ هم چپ‌به‌راست بماند (مثلِ «#۱۲» و «−۵»).
String ltrIsolate(String text) => '\u2066$text\u2069';

String thousandSeparator(int number){
  // منفی جدا حساب می‌شود، وگرنه «-,272,000» می‌شد
  if (number < 0) return ltrIsolate('−${thousandSeparator(-number)}');
  String price = number.toString();
  String priceInText = "";
  int counter = 0;
  for(int i = (price.length - 1);  i >= 0; i--){
    counter++;
    String str = price[i];
    if((counter % 3) != 0 && i !=0){
      priceInText = "$str$priceInText";
    }else if(i == 0 ){
      priceInText = "$str$priceInText";

    }else{
      priceInText = ",$str$priceInText";
    }
  }
  return priceInText.trim();
}