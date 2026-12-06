<template>
  <MaxWidth7xl>
    <div class="flex flex-col gap-6 max-w-4xl">
      <div>
        <h1 class="text-3xl font-bold">Manual</h1>
        <p class="text-base-content/70">Så fungerar SamVR för din roll.
          <span v-if="authStore.role">Du är inloggad som <b>{{ translateUserRole(authStore.role) }}</b>.</span>
        </p>
      </div>

      <div v-if="visibleSections.length > 1" role="tablist" class="tabs tabs-boxed flex-wrap w-fit">
        <a v-for="s in visibleSections" :key="s.id" role="tab" class="tab" :class="{ 'tab-active': s.id === activeId }"
          @click="activeId = s.id">{{ s.label }}</a>
      </div>

      <section v-if="active" class="flex flex-col gap-5">
        <h2 class="text-2xl font-bold">{{ active.title }}</h2>
        <p v-if="active.intro" class="text-base-content/80">{{ active.intro }}</p>

        <div v-for="(block, i) in active.blocks" :key="i" class="flex flex-col gap-2">
          <h3 class="text-lg font-semibold">{{ block.heading }}</h3>
          <p v-if="block.text">{{ block.text }}</p>
          <ul v-if="block.items" class="list-disc pl-6 flex flex-col gap-1">
            <li v-for="(it, j) in block.items" :key="j">{{ it }}</li>
          </ul>
          <ol v-if="block.steps" class="list-decimal pl-6 flex flex-col gap-1">
            <li v-for="(it, j) in block.steps" :key="j">{{ it }}</li>
          </ol>
          <figure v-if="block.image" class="mt-1">
            <img :src="`/manual/${block.image}`" :alt="block.caption ?? block.heading"
              class="rounded-lg border border-base-300 shadow-sm max-w-full" loading="lazy">
            <figcaption v-if="block.caption" class="text-xs text-base-content/60 mt-1">{{ block.caption }}</figcaption>
          </figure>
        </div>
      </section>
    </div>
  </MaxWidth7xl>
</template>

<script setup lang="ts">
import { computed, ref } from 'vue';
import { hasAtLeastSecurityRole, translateUserRole } from 'schemas';
import { useAuthStore } from '@/stores/authStore';
import MaxWidth7xl from '@/components/layout/MaxWidth7xl.vue';

interface ManualBlock {
  heading: string;
  text?: string;
  items?: string[];
  steps?: string[];
  image?: string;
  caption?: string;
}
interface ManualSection {
  id: string;
  label: string;
  title: string;
  intro?: string;
  blocks: ManualBlock[];
}

const authStore = useAuthStore();

const sections: ManualSection[] = [
  {
    id: 'oversikt',
    label: 'Översikt',
    title: 'Kom igång med SamVR',
    intro: 'SamVR är en webbaserad social VR-tjänst där du bygger egna 3D-miljöer, fyller dem med bilder, video och modeller och bjuder in andra att besöka dem. Du använder den i webbläsaren, på dator eller i VR-glasögon.',
    blocks: [
      {
        heading: 'Menyn högst upp',
        items: [
          'Start – dina VR-miljöer och knappen för att skapa nya.',
          'Min avatar – bygg och ändra din figur.',
          'Mediabibliotek – dina uppladdade filer.',
          'Min organisation och Hantera användare – för administratörer.',
          'Manual – den här sidan.',
          'Brevikonen uppe till höger öppnar dina meddelanden.',
        ],
      },
      {
        heading: 'Roller',
        text: 'Vad du får göra beror på din roll. Från lägst till högst: gäst, användare, moderator, administratör, huvudadministratör och överchef. Din roll står uppe till höger bredvid ditt användarnamn. Välj fliken för din roll ovan.',
      },
    ],
  },
  {
    id: 'gast',
    label: 'Gäst',
    title: 'Som gäst',
    intro: 'Som gäst har du inget konto. Du kan besöka miljöer som är publika eller olistade, men inte skapa egna.',
    blocks: [
      {
        heading: 'Besöka en miljö',
        items: [
          'Klicka på länken du har fått, eller välj en miljö i gästgalleriet på den publika sidan.',
          'Hoppa in i scenen och rör dig runt. Andra besökare ser du under "Personer i rummet".',
        ],
      },
    ],
  },
  {
    id: 'besokare',
    label: 'Användare utan byggrätt',
    title: 'Användare som inte kan skapa miljöer (till exempel elever)',
    intro: 'Din administratör har valt att du besöker miljöer i stället för att bygga egna.',
    blocks: [
      {
        heading: 'Start',
        text: 'På Start ser du de miljöer som delats med dig eller din organisation. Klicka på Besök för att gå in. Du ser inte knappen "Skapa ny VR-miljö". Behöver du kunna bygga, be en administratör ändra din roll.',
        image: '01-start.jpg',
        caption: 'Startsidan med VR-miljöer',
      },
      {
        heading: 'Min avatar',
        text: 'Här bygger du din egen figur som syns för andra. Välj Klassisk eller Människa (Ara 3D). För människan finns flikarna Start, Kropp, Ansikte & hår, Kläder, Extra och Färger. På Start klickar du Fortsätt bygga för att gå steg för steg, Slumpa utseende för ett förslag, eller väljer en färdig karaktär i listan.',
        image: '03-avatar.jpg',
        caption: 'Min avatar',
      },
      {
        heading: 'Meddelanden',
        text: 'Brevikonen uppe till höger visar meddelanden från din lärare eller administratör.',
      },
    ],
  },
  {
    id: 'byggare',
    label: 'Användare',
    title: 'Användare som kan skapa miljöer',
    intro: 'Du kan allt som ovan, och dessutom bygga egna miljöer.',
    blocks: [
      {
        heading: 'Skapa en miljö',
        steps: [
          'Klicka på "Skapa ny VR-miljö" på Start.',
          'Finns det färdiga miljöer får du välja en som utgångspunkt, eller "Tom miljö" för att börja från noll.',
          'Du kommer till redigeringssidan där du ger miljön ett namn och bygger vidare.',
        ],
      },
      {
        heading: 'Info och delning',
        text: 'Under Info ändrar du namn och beskrivning. Under Delning väljer du vem som kan besöka miljön: privat, olistad (den som har länken), publik eller organisationen. Med reglaget "Visa i gästgalleriet" syns miljön för gäster. Under "Dela med en ny person" söker du upp en användare och väljer om hen får redigera eller bara se.',
        image: '07-delning.jpg',
        caption: 'Fliken Delning',
      },
      {
        heading: 'Scen',
        items: [
          '3D-modell för miljön – ladda upp en egen eller klicka på "Välj färdig miljö".',
          'Navmesh – anger vilka ytor besökare kan gå på. Saknas den försöker programmet räkna ut det själv, vilket kan ge fel.',
          'Storlek på modellen.',
          'Startplats – klicka "Placera startplats" och sedan i 3D-modellen. Besökarna startar slumpmässigt inom cirkeln.',
          'Himlens färg.',
          'Med reglaget "visa navmesh" ser du var man kan gå.',
        ],
        image: '08-scen.jpg',
        caption: 'Fliken Scen',
      },
      {
        heading: 'Objekt och portaler',
        text: 'Under Objekt skapar du portaler till andra VR-miljöer: välj en miljö i listan och klicka sedan i 3D-modellen där portalen ska stå. Under "Utplacerade objekt" ser du allt som finns i miljön.',
      },
      {
        heading: 'Hoppa in i scenen',
        text: 'Klicka på "Hoppa in i scenen" under förhandsvisningen och välj Här (direkt i förhandsrutan) eller Helbild (helskärm med panel till höger). Knappen "Tillbaka till redigering" tar dig tillbaka.',
        image: '11-hoppain.jpg',
        caption: 'Valet mellan Här och Helbild',
      },
      {
        heading: 'Placera och ändra objekt',
        text: 'Öppna panelen Bibliotek, klicka på en fil och sedan på en yta i scenen för att placera ut den. Klicka på ett objekt för att markera det (röd ram) och öppna fliken Egenskaper. Klicka på en tom yta för att avmarkera.',
        image: '12-helbild.jpg',
        caption: 'Scenen i helbild med panelen Bibliotek',
      },
      {
        heading: 'Egenskaper',
        items: [
          'Position (x, y, z) – flytta objektet med reglagen, eller med knappen som låter dig klicka på en ny plats i scenen.',
          'Storlek – reglage eller skriv ett tal i rutan.',
          'Rotation – tre reglage med talfält i grader.',
          'Pilknapparna återställer storlek eller rotation.',
          'Stäng avmarkerar objektet, Radera tar bort det. Ändringar sparas automatiskt.',
        ],
        image: '13-egenskaper.jpg',
        caption: 'Ett markerat objekt med fliken Egenskaper',
      },
      {
        heading: 'Mediabibliotek',
        items: [
          'Ladda upp – klicka på knappen och välj en fil.',
          'Sök och filter – sök på filnamn och visa eller dölj bilder, videor, 3D-modeller och dokument.',
          'Döpa om – klicka på filen och sedan på pennan. Skriv det nya namnet och tryck Enter för att spara, eller Esc för att avbryta. Filändelsen ligger kvar.',
          'Ta bort – markera filen och klicka på papperskorgen.',
        ],
        image: '02-bibliotek.jpg',
        caption: 'Markerad fil med knapparna Döp om och Ta bort',
      },
    ],
  },
  {
    id: 'admin',
    label: 'Administratör',
    title: 'Administratör',
    intro: 'Du kan allt en användare kan, och ansvarar dessutom för din organisation: personer, enheter och inbjudningar.',
    blocks: [
      {
        heading: 'Menyn och startsidan',
        text: 'Menyn har Start, Min avatar, Mediabibliotek, Min organisation, Hantera användare och Manual. På Start ser du dina miljöer med din rättighetsnivå och knapparna Redigera och Besök. Du kan skapa nya miljöer med "Skapa ny VR-miljö".',
        image: '24-admin-start.jpg',
        caption: 'Startsidan som administratör',
      },
      {
        heading: 'Min organisation: Medlemmar',
        text: 'Här skapar du nya personer med användarnamn, lösenord på minst 8 tecken, roll och enheter. I listan nedanför ändrar du varje persons roll i organisationen och dess roll i varje enhet (Medlem eller Enhetsadmin) och väljer avdelning. Du kan också skapa ett nytt lösenord, ta bort personen ur organisationen eller radera kontot. Sök på användare, enhet eller avdelning.',
        image: '04-organisation.jpg',
        caption: 'Min organisation, fliken Medlemmar',
      },
      {
        heading: 'Rollerna i organisationen',
        items: [
          'Användare (kan inte skapa miljöer): för dem som bara ska besöka, till exempel elever.',
          'Medlem: kan skapa och bygga miljöer.',
          'Administratör: hanterar organisationen enligt den här sidan.',
        ],
      },
      {
        heading: 'Enheter och avdelningar',
        text: 'En enhet kan till exempel vara en skola, och inom den skapar du avdelningar som klasser eller team. Skriv ett namn och klicka "Lägg till enhet" eller "Lägg till" för en avdelning. Papperskorgen tar bort en enhet. Varje enhet och hela organisationen har ett eget mediabibliotek.',
        image: '25-admin-enheter.jpg',
        caption: 'Fliken Enheter',
      },
      {
        heading: 'Inbjudningar',
        text: 'Skapa en länk som personer använder för att skapa ett eget konto och gå med. Välj enhet, roll, hur många gånger länken får användas och hur många dagar den gäller, och skriv gärna en anteckning. Länken skickar du själv.',
        image: '26-admin-inbjudningar.jpg',
        caption: 'Fliken Inbjudningar',
      },
      {
        heading: 'Importera från Excel och Logga',
        text: 'Under "Importera från Excel" laddar du ned en mall, fyller i en person per rad och laddar upp den. Du får en förhandsgranskning innan något skapas, och kan låta enheter och avdelningar som saknas skapas samtidigt. Under Logga laddar du upp organisationens logga, som visas på organisationens miljöer och på gästsidorna (PNG, JPEG eller WebP). Du kan ta bort den igen.',
      },
      {
        heading: 'Hantera användare',
        text: 'Överst räknas personer, spärrade, de som aldrig loggat in och administratörer. Sök och filtrera på roll och status och sortera på namn, roll, skapad eller senast inloggad. "Lägg till användare" skapar en ny person och "Meddelande till alla" når hela organisationen.',
        image: '05-anvandare.jpg',
        caption: 'Hantera användare',
      },
      {
        heading: 'Ett enskilt konto',
        text: 'Klicka Öppna på en rad. Du kan ändra rollen i organisationen, skicka meddelande, skapa ett tillfälligt lösenord eller skriva ett eget på minst 8 tecken och spärra kontot med en valfri anledning (personen loggas ut direkt). "Ta bort ur organisationen" behåller kontot men tar bort åtkomsten till organisationens miljöer. "Radera kontot permanent" tar bort kontot och allt personen äger, för alltid, och kräver att du skriver användarnamnet. Enhet och avdelning ändrar du under Min organisation.',
        image: '27-admin-konto.jpg',
        caption: 'Ett konto öppnat från listan',
      },
      {
        heading: 'Filer',
        text: 'Du kan döpa om och ta bort filer som tillhör din organisation, även om någon annan har laddat upp dem.',
      },
    ],
  },
  {
    id: 'moderator',
    label: 'Moderator',
    title: 'Moderator',
    intro: 'Moderator ligger mellan användare och administratör. I SamVR fungerar rollen i dagsläget som en användare som får bygga miljöer.',
    blocks: [
      {
        heading: 'Menyn och startsidan',
        text: 'Menyn har Start, Min avatar, Mediabibliotek och Manual. Du ser inte Organisationer eller Hantera användare. På Start ser du dina egna miljöer och knappen "Skapa ny VR-miljö". Har du inga miljöer är listan tom.',
        image: '23-start-moderator.jpg',
        caption: 'Startsidan som moderator',
      },
      {
        heading: 'Vad du kan göra',
        items: [
          'Skapa, bygga och redigera egna miljöer, på samma sätt som en användare.',
          'Ladda upp och hantera egna filer i Mediabibliotek, inklusive att döpa om dem.',
          'Välja och ändra din avatar under Min avatar.',
        ],
      },
      {
        heading: 'Vad du inte kan göra',
        text: 'Du kan inte hantera organisationer eller användare, redigera andras miljöer eller ändra andras filer. Det kräver administratör eller högre.',
      },
    ],
  },
  {
    id: 'huvudadmin',
    label: 'Huvudadministratör',
    title: 'Huvudadministratör',
    intro: 'Huvudadministratör är rollen under överchef. Du ansvarar för hela plattformen och inte bara en organisation. I systemet heter rollen superadmin.',
    blocks: [
      {
        heading: 'Menyn och startsidan',
        text: 'Menyn har Start, Min avatar, Mediabibliotek, Organisationer, Hantera användare och Manual. På Start ser du alla miljöer på plattformen och får knappen "Redigera (admin)" på varje miljö, även sådana som tillhör andra. Du ser inte knappen "Färdiga miljöer", den är bara för överchef.',
        image: '21-start-huvudadmin.jpg',
        caption: 'Startsidan som huvudadministratör',
      },
      {
        heading: 'Organisationer',
        text: 'Under Organisationer ser du förfrågningar om nya organisationer och alla organisationer. Skapa en ny genom att skriva ett namn, välja typ och klicka Skapa. Klicka på en organisation för att hantera medlemmar, enheter, inbjudningar, import från Excel och logg. "Radera organisation" tar bort hela organisationen.',
        image: '17-organisationer.jpg',
        caption: 'Organisationer, här med KUNGSBACKA vald',
      },
      {
        heading: 'Hantera användare i hela plattformen',
        text: 'Här ser du alla konton, även privatpersoner utan organisation. Sök och filtrera på roll, organisation och status. "Skapa konto" lägger till ett nytt konto och "Meddelande till organisation" skickar ett meddelande.',
        image: '18-alla-anvandare.jpg',
        caption: 'Alla konton på plattformen',
      },
      {
        heading: 'Ett enskilt konto',
        text: 'Klicka Öppna på en rad. Du kan byta namn, skapa ett tillfälligt lösenord eller skriva ett eget på minst 8 tecken, skicka meddelande, spärra kontot med en valfri anledning (personen loggas ut direkt) eller radera kontot. Rollen kan du sätta till Administratör, Moderator eller Användare. Ändringen gäller från nästa inloggning, och personen loggas ut direkt. Rollerna huvudadministratör och överchef kan du inte tilldela.',
        image: '22-valj-roll.jpg',
        caption: 'Roller som en huvudadministratör kan tilldela',
      },
      {
        heading: 'Filer',
        text: 'Du kan döpa om och ta bort filer över hela plattformen.',
      },
    ],
  },
  {
    id: 'overchef',
    label: 'Överchef',
    title: 'Överchef',
    intro: 'Överchef är den högsta rollen. Du kan allt en huvudadministratör kan, och dessutom skapa och ta bort färdiga miljöer.',
    blocks: [
      {
        heading: 'Menyn och startsidan',
        text: 'Menyn har Start, Min avatar, Mediabibliotek, Organisationer, Hantera användare och Manual. På Start ser du alla miljöer på plattformen, och du får knappen "Redigera (admin)" på varje miljö, även sådana som tillhör andra. Uppe till höger på Start finns knappen "Färdiga miljöer", som bara överchef ser.',
        image: '15-start-overchef.jpg',
        caption: 'Startsidan som överchef',
      },
      {
        heading: 'Färdiga miljöer',
        text: 'Under "Färdiga miljöer" skapar du miljöer som alla som får skapa VR-miljöer kan utgå från.',
        steps: [
          'Fyll i namn och en kort beskrivning (valfri).',
          'Ladda upp 3D-modell och navmesh. Båda krävs.',
          'Ladda gärna upp en förhandsbild (valfritt).',
          'Klicka "Spara färdig miljö". Har du laddat upp fel fil klickar du "Rensa formuläret" och börjar om.',
        ],
        image: '16-fardiga-miljoer.jpg',
        caption: 'Sidan Färdiga miljöer med formuläret och listan över befintliga miljöer',
      },
      {
        heading: 'Så används en färdig miljö',
        text: 'När någon klickar "Skapa ny VR-miljö" på Start får hen först välja utgångspunkt: "Tom miljö" eller en av de färdiga. Samma val finns som knappen "Välj färdig miljö" i fliken Scen när man redigerar en miljö. Modellerna delas, men varje miljö har sina egna utplacerade objekt.',
        image: '20-valj-miljo.jpg',
        caption: 'Valet av utgångspunkt när en ny miljö skapas',
      },
      {
        heading: 'Ta bort en färdig miljö',
        text: 'Med knappen "Ta bort" under Befintliga färdiga miljöer tar du bort miljön ur listan. Miljöer som redan använder den fortsätter fungera, och filerna finns kvar. Filer som ingår i en färdig miljö kan inte raderas från biblioteket så länge miljön finns.',
      },
      {
        heading: 'Organisationer',
        text: 'Under Organisationer ser du förfrågningar om nya organisationer och listan över alla organisationer. Skapa en ny genom att skriva ett namn, välja typ (till exempel kommun eller företag) och klicka Skapa. Klicka på en organisation för att hantera den: medlemmar, enheter, inbjudningar, import från Excel och logg. Knappen "Radera organisation" tar bort hela organisationen.',
        image: '17-organisationer.jpg',
        caption: 'Organisationer, här med KUNGSBACKA vald',
      },
      {
        heading: 'Hantera användare i hela plattformen',
        text: 'Här ser du alla konton, även privatpersoner utan organisation. Överst finns räknare för konton, konton utan organisation, spärrade och de som aldrig loggat in. Sök och filtrera på roll, organisation och status. "Skapa konto" lägger till ett nytt konto och "Meddelande till organisation" skickar ett meddelande.',
        image: '18-alla-anvandare.jpg',
        caption: 'Alla konton på plattformen',
      },
      {
        heading: 'Ett enskilt konto',
        text: 'Klicka Öppna på en rad. Du ser när kontot skapades, senaste inloggning, antal egna miljöer, organisationer och rollen i dem. Här kan du byta namn, ändra rollen (gäller från nästa inloggning, och personen loggas ut direkt), skapa ett tillfälligt lösenord eller skriva ett eget på minst 8 tecken, skicka meddelande, spärra kontot med en valfri anledning (personen loggas ut direkt) eller radera kontot.',
        image: '19-anvandare-detalj.jpg',
        caption: 'Ett konto öppnat från listan',
      },
    ],
  },
];

// Each role only sees the manual that applies to it
function sectionIdsForRole(): string[] {
  const role = authStore.role;
  if (!role) return ['oversikt'];
  if (role === 'guest') return ['gast'];
  if (hasAtLeastSecurityRole(role, 'god')) return ['overchef'];
  if (hasAtLeastSecurityRole(role, 'superadmin')) return ['huvudadmin'];
  if (hasAtLeastSecurityRole(role, 'admin')) return ['admin'];
  if (role === 'moderator') return ['moderator'];
  return ['besokare', 'byggare'];
}

const visibleSections = computed(() => {
  const ids = sectionIdsForRole();
  return sections.filter(s => ids.includes(s.id));
});

const activeId = ref(visibleSections.value[0]?.id ?? 'oversikt');
const active = computed(() => visibleSections.value.find(s => s.id === activeId.value) ?? visibleSections.value[0]);
</script>
