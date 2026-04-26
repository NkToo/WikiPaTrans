# Refinement Review for Carl Gustaf Armfeldt

`translation.wiki` を壊さずに改善案を検討する段階です。

- ここで扱うのは翻訳記事として自然にするための追加改善だけです。
- 原文にない事実の追加や、出典のない拡張は行いません。
- 承認後は `refined_edit.wiki` を編集対象にし、最終成果物は `refined_translation.wiki` に出します。

## Proposed Improvements

### Term Checks

- refined_edit line 031: `ニーランド騎兵連隊`
  原語: `Nylands kavalleri`
  確度: `medium`
  要確認理由: 部隊名なので直訳が通っていても、日本語での慣用訳が別にある可能性がある。
  根拠: kavalleri は cavalry を指すため「騎兵連隊」という方向性自体は妥当。ただし部隊固有名の定着訳は未確認。
  原文: Like other members of his family, Armfelt devoted himself to war and at seventeen years' age joined Nylands kavalleri as a [[cadet]].
  現在の訳文: アルムフェルトは一族の他の成員と同様に軍事に身を投じ、17歳でニーランド騎兵連隊に[[士官候補生]]として加わった。

- refined_edit line 035: `副官長`
  原語: `generaladjutant`
  確度: `low`
  要確認理由: 軍職名で、時代や制度によって訳語が揺れやすい。
  根拠: 「副官長」は意味方向としてはあり得るが、当時のスウェーデン軍職名として定訳確認はできていない。
  原文: Due to his military experience, he was employed in the Finnish army as a generaladjutant in 1701 and stayed with this army for most of the [[Great Northern War]].
  現在の訳文: その軍歴を買われ、1701年にフィンランド軍の副官長として採用され、その後の[[大北方戦争]]の大半をこの軍とともに過ごした。

- refined_edit line 047: `イスネス`
  原語: `Isnäs`
  確度: `medium`
  要確認理由: 地名転写は日本語資料での表記揺れが起きやすい。
  根拠: 字面に沿えば「イスネス」は自然だが、日本語文献での優勢表記は未確認。
  原文: According to the Pernå parish records (cited by Hornborg, 1952) he died at [[Liljendal]] in [[Uusimaa (historical province)|Nyland]] on 24 October 1736, and was interred at Isnäs on 3 December 1736.<ref name=":0" /><ref name=":1" />
  現在の訳文: ホルンボリ（1952年）が引用するペルナ教区の記録によれば、彼は1736年10月24日に[[リルイェンダール]]の[[ウーシマー]]で死去し、1736年12月3日にイスネスに埋葬された<ref name=":0" /><ref name=":1" />。

### Explicit Name Suggestions

固有名詞化した方がよい一般名詞参照は、現時点では検出していません。

### Translation Quality Suggestions

- refined_edit line 041: `王がフレドリクステンで倒れた後`
  原文: `fell at Fredriksten`
  現在の訳文: 装備は不十分で、アルムフェルトは王がフレドリクステンで倒れた後に撤退した<ref name=":0" /><ref name=":1" />。
  理由: translation では source-faithful に保っているが、日本語記事としては主語と出来事を具体化した方が読みやすい。
  リンク対象: `{{仮リンク|フレドリクステン包囲戦|en|Siege of Fredriksten|redirect=1|label=フレドリクステン包囲戦}}`
  リンク判断: リンク化を検討する
  提案1: `カール12世がフレドリクステンで戦死した後`
  提案2: `カール12世が{{仮リンク|フレドリクステン包囲戦|en|Siege of Fredriksten|redirect=1|label=フレドリクステン包囲戦}}で戦死した後`

- refined_edit line 043: `道を失ってさまよった`
  原文: `wandered blindly in the mountains`
  現在の訳文: 厳寒のため、最初の日に[[案内人]]が死亡し、軍は{{仮リンク|シーラン山地|en|Sylan|redirect=1|label=シーラン山地}}で道を失ってさまよった。
  理由: 原文の意味は保っているが、日本語としては硬く不自然で、状況像もつかみにくい。
  提案1: `シーラン山地で道に迷ってさまよった`
  提案2: `シーラン山地で道に迷い、山中をさまよった`

- refined_edit line 043: `この撤退後に彼の軍を襲った惨事`
  原文: `The ensuing disaster that struck his army`
  現在の訳文: この撤退後に彼の軍を襲った惨事は、{{仮リンク|カロリーネル死の行進|en|Carolean Death March|redirect=1|label=カロリーネル死の行進}}として知られている。
  理由: 英語の構文に引きずられた訳で、日本語としては主語関係がやや重い。
  提案1: `その後、彼の軍を襲った惨事`

### Category Suggestions

- 日本語カテゴリが未確認のため英語のまま残した項目です。訳例は未検証の機械案です。
  - 元カテゴリ: `[[Category:Swedish Army generals]]`
    訳例（未確認）: `スウェーデンの陸軍大将`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `Swedish Army generals` -> JA案 `スウェーデンの陸軍大将` [proposal]
      - EN `Army generals` -> JA案 `陸軍大将` [exists]
      - EN `Military personnel by rank` -> JA案 `軍人` [exists]
    確度: `low`
  - 元カテゴリ: `[[Category:Caroleans]]`
    訳例（未確認）: `カロリーネル`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `Caroleans` -> JA案 `カロリーネル` [proposal]
      - EN `Swedish military personnel` -> JA案 `スウェーデンの軍人` [exists]
      - EN `Military personnel` -> JA案 `軍人` [exists]
    確度: `low`
  - 元カテゴリ: `[[Category:Swedish military personnel of the Nine Years' War]]`
    訳例（未確認）: `九年戦争期のスウェーデン軍人`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `Swedish military personnel of the Nine Years' War` -> JA案 `九年戦争期のスウェーデン軍人` [proposal]
      - EN `Nine Years' War military personnel` -> JA案 `九年戦争の人物` [proposal]
      - EN `Swedish military personnel` -> JA案 `スウェーデンの軍人` [exists]
    確度: `low`
  - 元カテゴリ: `[[Category:Swedish military personnel of the Great Northern War]]`
    訳例（未確認）: `大北方戦争期のスウェーデン軍人`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `Swedish military personnel of the Great Northern War` -> JA案 `大北方戦争期のスウェーデン軍人` [proposal]
      - EN `Great Northern War military personnel` -> JA案 `大北方戦争の人物` [proposal]
      - EN `Swedish military personnel` -> JA案 `スウェーデンの軍人` [exists]
    確度: `low`
  - 元カテゴリ: `[[Category:Armfelt family|Carl Gustaf]]`
    訳例（未確認）: `アルムフェルト家|カール・グスタフ`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `Armfelt family` -> JA案 `アルムフェルト家` [proposal]
      - EN `Swedish noble families` -> JA案 `スウェーデンの貴族` [exists]
      - EN `Families` -> JA案 `氏族` [exists]
    確度: `low`
  - 元カテゴリ: `[[Category:People from Swedish Ingria]]`
    訳例（未確認）: `スウェーデン領イングリア出身の人物`
    理由: 日本語版カテゴリの実在確認はまだしていないため、ここでは訳例だけを出しています。
    上流カテゴリ:
      - EN `People from Swedish Ingria` -> JA案 `スウェーデン領イングリア出身の人物` [proposal]
      - EN `People from Ingria` -> JA案 `イングリアの人物` [proposal]
      - EN `People by former country subdivision` -> JA案 `出身地別の人物` [exists]
    確度: `low`

## Human Approval

- [ ] `translation.wiki` は固定成果物として残す
- [ ] 提案された refinement を検討してよい
- [ ] 承認後は `refined_edit.wiki` を編集対象にする

