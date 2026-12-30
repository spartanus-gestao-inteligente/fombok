import "../../iso_codes/iso_code.dart";
import "../models/phone_metadata_formats.dart";

const metadataFormatsByIsoCode = <IsoCode, PhoneMetadataFormatDefinition>{
  IsoCode.BR: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{3,6})",
        nationalPrefixFormattingRule: null,
        leadingDigits: [
          "1(?:1[25-8]|2[357-9]|3[02-68]|4[12568]|5|6[0-8]|8[015]|9[0-47-9])|321|610"
        ],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["300|4(?:0[02]|37|86)", "300|4(?:0(?:0|20)|370|864)"],
        format: r"$1-$2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[2-57]", "[2357]|4(?:[0-24-9]|3(?:[0-689]|7[1-9]))"],
        format: r"$1-$2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{2,3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["(?:[358]|90)0"],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{5})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["9"],
        format: r"$1-$2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{4})(\d{4})",
        nationalPrefixFormattingRule: r"($FG)",
        leadingDigits: [
          "(?:[14689][1-9]|2[12478]|3[1-578]|5[13-5]|7[13-579])[2-57]"
        ],
        format: r"$1 $2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{5})(\d{4})",
        nationalPrefixFormattingRule: r"($FG)",
        leadingDigits: ["[16][1-9]|[2-57-9]"],
        format: r"$1 $2-$3",
        intlFormat: null,
      )
    ],
  ),
  IsoCode.CN: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{5,6})",
        nationalPrefixFormattingRule: null,
        leadingDigits: [
          "1(?:00|2[13])|9[56]",
          "1(?:00|2(?:1|39))|9[56]",
          "1(?:00|2(?:1|395))|9[56]"
        ],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{5,6})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[1-9]12", "[1-9]123"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{5})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["101", "1010", "10100"],
        format: r"$1 $2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{5,6})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "(?:10|2[0-57-9])[19]|3(?:[15]|35|49|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7|8[23])|5(?:[1357]|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|3|4[13]|5[1-5]|9[0-35-9])|[39]7[0-79]",
          "10(?:12|9[56])|2[0-57-9](?:1[02]|9[56])|(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|3\\d|4[13]|5[1-5]|7[0-79]|9[0-35-9]))1",
          "10(?:123|9[56])|2[0-57-9](?:1(?:00|23)|9[56])|(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|3\\d|4[13]|5[1-5]|7[0-79]|9[0-35-9]))12",
          "10(?:123|9[56])|2[0-57-9](?:1(?:00|23)|9[56])|(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|3\\d|4[13]|5[1-5]|7[0-79]|9[0-35-9]))123"
        ],
        format: r"$1 $2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: [
          "[1-9]",
          "1[1-9]|26|[3-9]|(?:10|2[0-57-9])(?:[0-8]|9[0-47-9])",
          "1[1-9]|26|[3-9]|(?:10|2[0-57-9])(?:[02-8]|1(?:0[1-9]|[13-9]|2[0-24-9])|9[0-47-9])",
          "1[1-9]|26|3(?:[0268]|3[0-46-9]|4[0-8]|78|9[079])|4(?:[049]|1[034]|2[02-68]|[35]0|6[0-356]|8[014-9])|5(?:0|2[0-24-689]|4[0-2457-9]|6[057-9]|8[1-9]|90)|6(?:[0-24578]|3[046-9]|6[14-79]|9[03-9])|7(?:0[02-9]|2[0135-79]|3[23]|4[0-27-9]|6[1457]|8)|8(?:[046]|1[01459]|2[0-489]|5[023]|8[0-2459]|9[09])|9(?:0[0457]|1[08]|[268]|4[024-9]|5[06-9]|78|94)|(?:10|2[0-57-9])(?:[02-8]|1(?:0[1-9]|[13-9]|2[0-24-9])|9[0-47-9])|(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|3\\d|4[13]|5[1-5]|7[0-79]|9[0-35-9]))(?:[02-9]|1(?:[013-9]|2[0-24-9]))"
        ],
        format: r"$1 $2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["101", "1010"],
        format: r"$1 $2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["16[08]"],
        format: r"$1 $2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{8,9})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["106", "106[23689]", "106(?:[268]|[39][0-49])"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{5,6})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "3(?:[15]|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7|8[23])|5(?:[1357]|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]|4[13]|5[1-5])",
          "(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]\\d|4[13]|5[1-5]))[19]",
          "(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]\\d|4[13]|5[1-5]))(?:10|9[56])",
          "(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]\\d|4[13]|5[1-5]))(?:100|9[56])"
        ],
        format: r"$1 $2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: [
          "[1-9]",
          "1(?:0(?:[02-578]|1[1-9]|6[013-579]|9[0-47-9])|[1-9])|2(?:[0-57-9](?:[0-8]|9[0-47-9])|6)|[3-9]",
          "1(?:0(?:[02-578]|1[1-9]|6(?:[01457]|[39][5-8])|9[0-47-9])|[1-9])|26|3(?:[0268]|3[0-46-9]|4[0-8]|78|9[079])|4(?:[049]|1[034]|2[02-68]|[35]0|6[0-356]|8[014-9])|5(?:0|2[0-24-689]|4[0-2457-9]|6[057-9]|8[1-9]|90)|6(?:[0-24578]|3[046-9]|6[14-79]|9[03-9])|7(?:0[02-9]|2[0135-79]|3[23]|4[0-27-9]|6[1457]|8)|8(?:[046]|1[01459]|2[0-489]|5[023]|8[0-2459]|9[09])|9(?:0[0457]|1[08]|[268]|4[024-9]|5[06-9])|(?:2[0-57-9]|3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]\\d|4[13]|5[1-5]))(?:[0-8]|9[0-47-9])",
          "1(?:0(?:[02-578]|1[1-9]|6(?:[01457]|[39][5-8])|9[0-47-9])|[1-9])|2(?:[0-57-9](?:[0-8]|9[0-47-9])|6)|3(?:[0268]|3[0-46-9]|4[0-8]|78|9[079])|4(?:[049]|1[034]|2[02-68]|[35]0|6[0-356]|8[014-9])|5(?:0|2[0-24-689]|4[0-2457-9]|6[057-9]|8[1-9]|90)|6(?:[0-24578]|3[046-9]|6[14-79]|9[03-9])|7(?:0[02-9]|2[0135-79]|3[23]|4[0-27-9]|6[1457]|8)|8(?:[046]|1[01459]|2[0-489]|5[023]|8[0-2459]|9[09])|9(?:0[0457]|1[08]|[268]|4[024-9]|5[06-9])|(?:3(?:[15]\\d|35|49|7[0-79]|9[1-68])|4(?:1[125-9]|2[179]|[35][1-9]|6[47-9]|7\\d|8[23])|5(?:[1357]\\d|2[37]|4[36]|6[1-46]|80|9[1-9])|6(?:3[1-35]|6[0238]|9[12])|7(?:01|[1579]\\d|2[248]|3[014-9]|4[3-6]|6[023689])|8(?:1[236-8]|2[5-7]|[37]\\d|5[14-9]|8[36-8]|9[1-8])|9(?:0[1-3689]|1[1-79]|[379]\\d|4[13]|5[1-5]))(?:[02-8]|1(?:0[1-9]|[1-9])|9[0-47-9])"
        ],
        format: r"$1 $2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[48]0"],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{4})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "10|2(?:[02-57-9]|1[1-9])",
          "10|2(?:[02-57-9]|1[1-9])",
          "10[0-79]|2(?:[02-57-9]|1[1-79])|(?:10|21)8(?:0[1-9]|[1-9])"
        ],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "3(?:[3-59]|7[02-6])|4(?:1[25-9]|[26-8]|3[3-9]|5[2-9])|5(?:3[03-9]|[468]|7[028]|9[2-46-9])|6|7(?:[0-247]|3[04-9]|5[0-4689]|6[2368])|8(?:[1-358]|9[1-7])|9(?:[013479]|5[1-5])|(?:31|55|79|87)[02-9]"
        ],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{7,8})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["9"],
        format: r"$1 $2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{4})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["[3-578]"],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["1[3-9]"],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{11,12})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["106"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{3})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["[12]"],
        format: r"$1 $2 $3 $4",
        intlFormat: null,
      )
    ],
  ),
  IsoCode.ES: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["905", "905[124578]"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{6})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[79]9"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{3})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[89]00"],
        format: r"$1 $2 $3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{2})(\d{2})(\d{2})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[4-9]"],
        format: r"$1 $2 $3 $4",
        intlFormat: null,
      )
    ],
  ),
  IsoCode.FR: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["10"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["1"],
        format: r"$1 $2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{2})(\d{2})(\d{2})",
        nationalPrefixFormattingRule: r"$NP $FG",
        leadingDigits: ["8"],
        format: r"$1 $2 $3 $4",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d)(\d{2})(\d{2})(\d{2})(\d{2})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["[1-79]"],
        format: r"$1 $2 $3 $4 $5",
        intlFormat: null,
      )
    ],
  ),
  IsoCode.JP: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["007", "0077", "00777", "00777[01]"],
        format: r"$1-$2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{8,10})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["000"],
        format: r"$1",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{3})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["(?:12|57|99)0"],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d)(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "1(?:26|3[79]|4[56]|5[4-68]|6[3-5])|499|5(?:76|97)|746|8(?:3[89]|47|51)|9(?:80|9[16])",
          "1(?:267|3(?:7[247]|9[278])|466|5(?:47|58|64)|6(?:3[245]|48|5[4-68]))|499[2468]|5(?:76|97)9|7468|8(?:3(?:8[7-9]|96)|477|51[2-9])|9(?:802|9(?:1[23]|69))|1(?:45|58)[67]",
          "1(?:267|3(?:7[247]|9[278])|466|5(?:47|58|64)|6(?:3[245]|48|5[4-68]))|499[2468]|5(?:769|979[2-69])|7468|8(?:3(?:8[7-9]|96[2457-9])|477|51[2-9])|9(?:802|9(?:1[23]|69))|1(?:45|58)[67]"
        ],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["60"],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d)(\d{4})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "3|4(?:2[09]|7[01])|6[1-9]",
          "3|4(?:2(?:0|9[02-69])|7(?:0[019]|1))|6[1-9]"
        ],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: [
          "1(?:1|5[45]|77|88|9[69])|2(?:2[1-37]|3[0-269]|4[59]|5|6[24]|7[1-358]|8[1369]|9[0-38])|4(?:[28][1-9]|3[0-57]|[45]|6[248]|7[2-579]|9[29])|5(?:2|3[0459]|4[0-369]|5[29]|8[02389]|9[0-389])|7(?:2[02-46-9]|34|[58]|6[0249]|7[57]|9[2-6])|8(?:2[124589]|3[26-9]|49|51|6|7[0-468]|8[68]|9[019])|9(?:[23][1-9]|4[15]|5[138]|6[1-3]|7[156]|8[189]|9[1-489])",
          "1(?:1|5(?:4[018]|5[017])|77|88|9[69])|2(?:2(?:[127]|3[014-9])|3[0-269]|4[59]|5(?:[1-3]|5[0-69]|9[19])|62|7(?:[1-35]|8[0189])|8(?:[16]|3[0134]|9[0-5])|9(?:[028]|17))|4(?:2(?:[13-79]|8[014-6])|3[0-57]|[45]|6[248]|7[2-47]|8[1-9]|9[29])|5(?:2|3(?:[045]|9[0-8])|4[0-369]|5[29]|8[02389]|9[0-3])|7(?:2[02-46-9]|34|[58]|6[0249]|7[57]|9(?:[23]|4[0-59]|5[01569]|6[0167]))|8(?:2(?:[1258]|4[0-39]|9[0-2469])|3(?:[29]|60)|49|51|6(?:[0-24]|36|5[0-3589]|7[23]|9[01459])|7[0-468]|8[68])|9(?:[23][1-9]|4[15]|5[138]|6[1-3]|7[156]|8[189]|9(?:[1289]|3[34]|4[0178]))|(?:264|837)[016-9]|2(?:57|93)[015-9]|(?:25[0468]|422|838)[01]|(?:47[59]|59[89]|8(?:6[68]|9))[019]",
          "1(?:1|5(?:4[018]|5[017])|77|88|9[69])|2(?:2[127]|3[0-269]|4[59]|5(?:[1-3]|5[0-69]|9(?:17|99))|6(?:2|4[016-9])|7(?:[1-35]|8[0189])|8(?:[16]|3[0134]|9[0-5])|9(?:[028]|17))|4(?:2(?:[13-79]|8[014-6])|3[0-57]|[45]|6[248]|7[2-47]|9[29])|5(?:2|3(?:[045]|9(?:[0-58]|6[4-9]|7[0-35689]))|4[0-369]|5[29]|8[02389]|9[0-3])|7(?:2[02-46-9]|34|[58]|6[0249]|7[57]|9(?:[23]|4[0-59]|5[01569]|6[0167]))|8(?:2(?:[1258]|4[0-39]|9[0169])|3(?:[29]|60|7(?:[017-9]|6[6-8]))|49|51|6(?:[0-24]|36[2-57-9]|5(?:[0-389]|5[23])|6(?:[01]|9[178])|7(?:2[2-468]|3[78])|9[0145])|7[0-468]|8[68])|9(?:4[15]|5[138]|7[156]|8[189]|9(?:[1289]|3(?:31|4[357])|4[0178]))|(?:8294|96)[1-3]|2(?:57|93)[015-9]|(?:223|8699)[014-9]|(?:25[0468]|422|838)[01]|(?:48|8292|9[23])[1-9]|(?:47[59]|59[89]|8(?:68|9))[019]"
        ],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{2})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["[14]|[289][2-9]|5[3-9]|7[2-4679]"],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{2})(\d{3,4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["007", "0077"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{2})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["008"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["800"],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{2})(\d{4})(\d{4})",
        nationalPrefixFormattingRule: r"$NP$FG",
        leadingDigits: ["[25-9]"],
        format: r"$1-$2-$3",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{3})(\d{3,4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["0"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{4})(\d{4,5})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["0"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{5})(\d{5,6})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["0"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{4})(\d{6})(\d{6,7})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["0"],
        format: r"$1-$2-$3",
        intlFormat: r"NA",
      )
    ],
  ),
  IsoCode.US: PhoneMetadataFormatListDefinition(
    formats: [
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["310"],
        format: r"$1-$2",
        intlFormat: null,
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[24-9]|3(?:[02-9]|1[1-9])"],
        format: r"$1-$2",
        intlFormat: r"NA",
      ),
      PhoneMetadataFormat(
        pattern: r"(\d{3})(\d{3})(\d{4})",
        nationalPrefixFormattingRule: null,
        leadingDigits: ["[2-9]"],
        format: r"($1) $2-$3",
        intlFormat: r"$1-$2-$3",
      )
    ],
  ),
};
