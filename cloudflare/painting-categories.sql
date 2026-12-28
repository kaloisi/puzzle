-- Painter and type categories for the paintings in `schedules`.
--
-- categories:          one row per painter and per type of painting.
-- schedule_categories: links a painting (schedules.rowid, the id that /all returns)
--                      to its categories.
--
-- Safe to run again: it only adds what is missing and never changes `schedules`.
-- Run it before deploying a worker that reads these tables:
--   npx wrangler d1 execute puzzle-db --remote --file=painting-categories.sql

CREATE TABLE IF NOT EXISTS categories (
  id INTEGER PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('painter', 'type')),
  name TEXT NOT NULL,
  UNIQUE (kind, name)
);

CREATE TABLE IF NOT EXISTS schedule_categories (
  schedule_id INTEGER NOT NULL,
  category_id INTEGER NOT NULL REFERENCES categories (id),
  PRIMARY KEY (schedule_id, category_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS schedule_categories_by_category
  ON schedule_categories (category_id);

INSERT OR IGNORE INTO categories (kind, name) VALUES
  ('type', 'Landscape'),
  ('type', 'Portrait'),
  ('type', 'Everyday Life'),
  ('type', 'Seascape'),
  ('type', 'Cityscape'),
  ('type', 'Still Life & Flowers'),
  ('type', 'History'),
  ('type', 'Symbolic & Imaginary'),
  ('type', 'Religious'),
  ('type', 'Mythology & Literature'),
  ('type', 'Interior'),
  ('type', 'Animals'),
  ('type', 'Abstract');

INSERT OR IGNORE INTO categories (kind, name) VALUES
  ('painter', 'Claude Monet'),
  ('painter', 'Vincent van Gogh'),
  ('painter', 'Pieter Bruegel the Elder'),
  ('painter', 'Caspar David Friedrich'),
  ('painter', 'Johannes Vermeer'),
  ('painter', 'Georges Seurat'),
  ('painter', 'Henri Rousseau'),
  ('painter', 'J. M. W. Turner'),
  ('painter', 'Jacques-Louis David'),
  ('painter', 'Rembrandt'),
  ('painter', 'Albert Bierstadt'),
  ('painter', 'Gustav Klimt'),
  ('painter', 'Hieronymus Bosch'),
  ('painter', 'Hiroshige'),
  ('painter', 'John Singer Sargent'),
  ('painter', 'Leonardo da Vinci'),
  ('painter', 'Paul Cézanne'),
  ('painter', 'Paul Gauguin'),
  ('painter', 'Pierre-Auguste Renoir'),
  ('painter', 'Édouard Manet'),
  ('painter', 'Albrecht Dürer'),
  ('painter', 'Camille Pissarro'),
  ('painter', 'Canaletto'),
  ('painter', 'Diego Velázquez'),
  ('painter', 'Edgar Degas'),
  ('painter', 'Francisco Goya'),
  ('painter', 'Giuseppe Arcimboldo'),
  ('painter', 'Gustave Caillebotte'),
  ('painter', 'Hokusai'),
  ('painter', 'Ilya Repin'),
  ('painter', 'James McNeill Whistler'),
  ('painter', 'Jan van Eyck'),
  ('painter', 'John Constable'),
  ('painter', 'John William Waterhouse'),
  ('painter', 'Raphael'),
  ('painter', 'Sandro Botticelli'),
  ('painter', 'Thomas Cole'),
  ('painter', 'Titian'),
  ('painter', 'Winslow Homer'),
  ('painter', 'Albrecht Altdorfer'),
  ('painter', 'Alphonse Mucha'),
  ('painter', 'Antoine Watteau'),
  ('painter', 'Arkhip Kuindzhi'),
  ('painter', 'Arnold Böcklin'),
  ('painter', 'Berthe Morisot'),
  ('painter', 'Caravaggio'),
  ('painter', 'Claude Lorrain'),
  ('painter', 'Edvard Munch'),
  ('painter', 'Emanuel Leutze'),
  ('painter', 'Eugène Delacroix'),
  ('painter', 'Frederic Edwin Church'),
  ('painter', 'Georges de La Tour'),
  ('painter', 'Giorgione'),
  ('painter', 'Gustave Courbet'),
  ('painter', 'Hans Holbein the Younger'),
  ('painter', 'Henri de Toulouse-Lautrec'),
  ('painter', 'Ivan Aivazovsky'),
  ('painter', 'Ivan Shishkin'),
  ('painter', 'Jacob van Ruisdael'),
  ('painter', 'Jean-Auguste-Dominique Ingres'),
  ('painter', 'Jean-François Millet'),
  ('painter', 'Jean-Honoré Fragonard'),
  ('painter', 'Jean-Léon Gérôme'),
  ('painter', 'Joaquín Sorolla'),
  ('painter', 'John Everett Millais'),
  ('painter', 'Joseph Wright of Derby'),
  ('painter', 'Mary Cassatt'),
  ('painter', 'Michelangelo'),
  ('painter', 'Nicolas Poussin'),
  ('painter', 'Paolo Uccello'),
  ('painter', 'Paul Signac'),
  ('painter', 'Peter Paul Rubens'),
  ('painter', 'Thomas Gainsborough'),
  ('painter', 'Théodore Géricault'),
  ('painter', 'Wassily Kandinsky'),
  ('painter', 'William-Adolphe Bouguereau');

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Landscape'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Starry_Night_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Hunters_in_the_Snow_(Winter)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Wanderer_above_the_sea_of_fog.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Constable_The_Hay_Wain.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder-_The_Harvesters_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Magpie_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Water_Lilies_-_1906,_Ryerson.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheatfield_with_crows_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Haystacks,_end_of_Summer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bridge_over_a_Pond_of_Water_Lilies_MET_DT1854.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Poppy_Field_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheat_Field_with_Cypresses_(National_Gallery_version).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Olive_Trees_-_Google_Art_Project_(Minneapolis_Institute_of_Arts).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Katsushika_Hokusai_-_Fine_Wind,_Clear_Morning_(Gaif%C5%AB_kaisei)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ando_Hiroshige_-_Plum_Garden,_Kameido_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Turner_-_Rain,_Steam_and_Speed_-_National_Gallery_file.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cole_Thomas_The_Oxbow_(The_Connecticut_River_near_Northampton_1836).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Bierstadt_-_The_Rocky_Mountains,_Lander%27s_Peak.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Church_Heart_of_the_Andes.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Whistler-Nocturne_in_black_and_gold.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Shishkin,_Ivan_-_Morning_in_a_Pine_Forest.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich%27s_Chalk_Cliffs_on_R%C3%BCgen.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giorgione_-_The_Tempest.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacob_Isaackszoon_van_Ruisdael_-_The_Jewish_Cemetery_(1654_or_1655).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Friedrich_-_Two_Men_Contemplating_the_Moon.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Abtei_im_Eichwald_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Constable_-_Wivenhoe_Park,_Essex_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Bierstadt_-_Among_the_Sierra_Nevada,_California_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bierstadt_Albert_Merced_River_Yosemite_Valley.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Kuindzhi_Moonlit_night_on_the_Dnieper_1880_grm_x2.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_The_Water-Lily_Pond_(National_Gallery,_London).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheatfield_under_thunderclouds_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_C%C3%A9zanne_-_Mont_Sainte-Victoire_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%E6%9D%B1%E6%B5%B7%E9%81%93%E4%BA%94%E5%8D%81%E4%B8%89%E6%AC%A1%E4%B9%8B%E5%86%85_%E8%92%B2%E5%8E%9F_%E5%A4%9C%E3%81%AE%E9%9B%AA-Evening_Snow_at_Kanbara,_from_the_series_%22Fifty-three_Stations_of_the_T%C5%8Dkaid%C5%8D%22_MET_DP109333.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Bloeiende_pruimenboomgaard-_naar_Hiroshige_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Farming_Village_at_Twilight,_1884_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sunset_at_Montmajour_1888_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Enclosed_Field_with_Ploughman_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Farmhouse_in_Provence,_1888,_Vincent_van_Gogh,_NGA.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Pink_peach_trees_(''Souvenir_de_Mauve'')_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Bl%C3%BChender_Obstgarten3.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Thatched_Cottages_at_Cordeville,_1890_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Plain_at_Auvers_with_rain_clouds_-_Vincent_Van_Gogh_(unframed).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Green_Field_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Houses_at_Auvers_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Two_Poplars_in_the_Alpilles_near_Saint-R%C3%A9my,_by_Vincent_Van_Gogh,_Cleveland_Museum_of_Art,_1958.32.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Sower_-_c._17-28_June_1888.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Road_with_Cypress_and_Star_-_c._12-15_May_1890.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Passeio_ao_Crep%C3%BAsculo.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheat_Fields_with_Reaper,_Auvers_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ernte_in_der_Prov%C3%A9nce.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winter_(The_Vicarage_Garden_under_Snow)_-_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_Cypresses_1889.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Au_bord_du_fjord,_pr%C3%A8s_Christiania_(1895)_Claude_Monet_(W_1403).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bassin_aux_nymph%C3%A9as,_les_rosiers_(1913)_Claude_Monet_(1781).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_Seine_en_automne_(1876)_Claude_Monet_(W_426).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_Seine_%C3%A0_Port-Villez_(1885)_Claude_Monet_(W_1004).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_d''avoine_et_de_coquelicots_(1890)_Claude_Monet_(W1256).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_d''iris_%C3%A0_Giverny_(1887)_Claude_Monet_(W_1138).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_%C3%A0_Giverny_(1885)_Claude_Monet_(W_1124).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Chemin_dans_le_brouillard_(1879)_Claude_Monet_(W_1130a).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_(French_-_Wheatstacks,_Snow_Effect,_Morning_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Argenteuil,_c._1872,_NGA_52186.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Bords_de_l''eau_(1874)_(W_329).png?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Champ_de_coquelicots_pr%C3%A8s_de_V%C3%A9theuil.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_La_Route_de_la_ferme_Saint-Sim%C3%A9on.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Les_peupliers_-_Dallas_museum_of_Art_(W_1304).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Poppy_Field_in_a_Hollow_near_Giverny_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_Les_canotiers_%C3%A0_Argenteuil_Nahmad_collection.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_The_Bridge_at_Argenteuil.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cour_de_ferme_(1878)_Claude_Monet_(W_494).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Effet_de_printemps_%C3%A0_Giverny_(1890)_Claude_Monet_(W_1245).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Inondation_%C3%A0_Giverny_(1886)_Claude_Monet_(W_1058).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Japanese_Footbridge,_Giverny_(1895)_Claude_Monet_-_Philadelphia_Museum_of_Art_-_Inv.1993-151-2_(W_1419).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''ENTR%C3%89E_DE_GIVERNY_EN_HIVER_(1885)_Claude_Monet_(W_967).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''HIVER,_PR%C3%88S_DE_LAVACOURT_(1880)_Claude_Monet_(W_573).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_ROUTE_DE_LA_FERME_SAINT-SIM%C3%89ON_EN_HIVER_(1867)_Claude_Monet_(W81).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_SEINE_%C3%80_BOUGIVAL_(1869)_Claude_Monet_(W143).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Chapelle_de_Notre-Dame-de-Gr%C3%A2ce,_Honfleur_(1864)_Claude_Monet_(W_35).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Maison_%C3%A0_travers_les_roses_(c.1925-26)_Claude_Monet_(W1960).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Prairie_fleurie_(1885)_Claude_Monet_(W996).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Route_de_V%C3%A9theuil_(1880)_Claude_Monet_(W_584).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_au_Petit-Gennevilliers_(1872)_Claude_Monet_(W228).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_pr%C3%A8s_de_Giverny_(1888)_Claude_Monet_(W_1211).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_%C3%A0_Argenteuil_(1875)_Claude_Monet_(W_373).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_%C3%A0_Argenteuil_(1877)_Claude_Monet_(W_452).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_maison_dans_les_roses_(1925)_Claude_Monet_(W1953).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Chemin_d''Epinay,_effet_de_neige_(1876)_Claude_Monet_(W388).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Saule_(1885)_Claude_Monet_(W_983).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Nymph%C3%A9as_(1918)_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Peupliers_%C3%A0_Giverny_(1887)_Claude_Monet_(W_1156).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Matin%C3%A9e_sur_la_Seine_(1896)_Claude_Monet_(W1436).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paysage_%C3%A0_Port-Villez_(1885)_Claude_Monet_(W_1003).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Poirier_en_fleurs_(1885)_Claude_Monet_(W_988).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Prairie,_ciel_nuageux_(1890)_Claude_Monet_(W1246).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/P%C3%A9niches_%C3%A0_Asni%C3%A8res_(1873)_Claude_Monet_(W_270).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/ROUTE_DE_GIVERNY_EN_HIVER_(1885)_Claude_Monet_(W_968).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Voilier_sur_le_petit_bras_de_la_Seine,_Argenteuil_(1872)_Claude_Monet_(W_200).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vue_d''Argenteuil_(1872)_Claude_Monet_(W_235).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%80_travers_les_Arbres,_%C3%8Ele_de_la_Grande_Jatte_(1878)_Claude_Monet_(W458).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%89tude_de_joncs_(1876)_Claude_Monet_(W_430).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Portrait'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/1665_Girl_with_a_Pearl_Earring.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Night_Watch_-_HD.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Eyck_-_Arnolfini_Portrait.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Mona_Lisa,_by_Leonardo_da_Vinci,_from_C2RMF_retouched.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Whistlers_Mother_high_res.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_van_Rijn_-_Self-Portrait_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-Portrait_-_Google_Art_Project_(454045).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustav_Klimt_-_Portr%C3%A4t_der_Adele_Bloch-Bauer_I_(1907).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Hans_Holbein_the_Younger_-_The_Ambassadors_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Madame_X_(Madame_Pierre_Gautreau),_John_Singer_Sargent,_1884_(unfree_frame_crop).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir_-_Two_Sisters_(On_the_Terrace)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Courbet_-_Le_D%C3%A9sesp%C3%A9r%C3%A9_(1843).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Las_Meninas,_by_Diego_Vel%C3%A1zquez,_from_Prado_in_Google_Earth.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_-_The_Anatomy_Lesson_of_Dr_Nicolaes_Tulp.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_Harmensz._van_Rijn_-_Portret_van_een_paar_als_oudtestamentische_figuren,_genaamd_''Het_Joodse_bruidje''_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Lady_with_an_Ermine_-_Leonardo_da_Vinci_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/D%C3%BCrer_-_Selbstbildnis_im_Pelzrock_-_im_Rahmen.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Thomas_Gainsborough_-_The_Blue_Boy_(1770).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_The_Emperor_Napoleon_in_His_Study_at_the_Tuileries_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean_Auguste_Dominique_Ingres,_La_Grande_Odalisque,_1814.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet_-_Olympia_-_Google_Art_Project_3.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_la_courtisane.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Girl_in_White_by_Vincent_Van_Gogh_-_NGA.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Il_giardiniere_(Vincent_Van_Gogh).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Adeline_Ravoux,_by_Vincent_van_Gogh,_Cleveland_Museum_of_Art,_1958.31.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Dr_Paul_Gachet_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Marguerite_Gachet_am_Klavier.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh%E2%80%93Portrait_of_Augustine_Roulin.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Paul_Gauguin_(Man_in_a_Red_Beret).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_self-portrait_dedicated_to_Gauguin.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-Portrait_with_Bandaged_Ear_1889_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_Self-Portrait_with_Grey_Felt_Hat_1886-87_Rijksmuseum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-portrait_with_pipe_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Autoportret_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_M%C3%A9ditation._Madame_Monet_au_canap%C3%A9.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Portrait_d''Andr%C3%A9_Lauvray_(1880)_Claude_Monet_(W_620).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Portrait_de_L%C3%A9on_Monet,_1874,_Claude_Monet.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Everyday Life'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/A_Sunday_on_La_Grande_Jatte,_Georges_Seurat,_1884.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir_-_Luncheon_of_the_Boating_Party_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Woman_with_a_Parasol_-_Madame_Monet_and_Her_Son_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Johannes_Vermeer_-_Het_melkmeisje_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir,_Le_Moulin_de_la_Galette.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edgar_Degas_-_The_Ballet_Class_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet_-_Luncheon_on_the_Grass_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Baigneurs_a_Asnieres.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_Gauguin_056.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edgar_Degas_-_Blue_Dancers_(1898_Pushkin_Museum).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet,_A_Bar_at_the_Folies-Berg%C3%A8re.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Berthe_Morisot_-_The_Cradle_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Mary_Cassatt_-_The_Child%27s_Bath_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Brueghel_the_Elder_-_The_Dutch_Proverbs_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Peasant_Wedding_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Singer_Sargent_-_Carnation,_Lily,_Lily,_Rose_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ilya_Repin_-_Barge_Haulers_on_the_Volga_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Georges_Seurat,_Circus_Sideshow,_1887%E2%80%9388.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Honor%C3%A9_Fragonard_-_The_Swing_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Fran%C3%A7ois_Millet_-_Gleaners_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Caillebotte-Floor-scrapers_(1876).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jan_Vermeer_-_The_Art_of_Painting_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Children%E2%80%99s_Games_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_d._%C3%84._066.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Tricheur_%C3%A0_l''as_de_carreau_-_Georges_de_La_Tour_-_Mus%C3%A9e_du_Louvre_Peintures_RF_1972_8.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/An_Experiment_on_a_Bird_in_an_Air_Pump_by_Joseph_Wright_of_Derby,_1768.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Singer_Sargent_-_El_Jaleo.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Joaqu%C3%ADn_Sorolla_y_Bastida_-_Strolling_along_the_Seashore_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_potato_eaters_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Joueurs_de_cartes,_par_Paul_C%C3%A9zanne.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Georges_Seurat_-_Le_Chahut_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_de_Toulouse-Lautrec_-_At_the_Moulin_Rouge_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Noon,_rest_from_work_-_Van_Gogh.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Alice_Hosched%C3%A9_au_jardin_(1881)_Claude_Monet_(W_680).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Le_D%C3%A9jeuner_sur_l''herbe_-_1866.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Seascape'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Tsunami_by_hokusai_19th_century.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_Impression,_soleil_levant.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Turner,_J._M._W._-_The_Fighting_T%C3%A9m%C3%A9raire_tugged_to_her_last_Berth_to_be_broken.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Das_Eismeer_-_Hamburger_Kunsthalle_-_02.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winslow_Homer_-_The_Gulf_Stream_-_Metropolitan_Museum_of_Art.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Aivazovsky,_Ivan_-_The_Ninth_Wave.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_Signac_-_The_Port_of_Saint-Tropez_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Lorrain_-_Seaport_with_the_Embarkation_of_the_Queen_of_Sheba_-_WGA05002.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Slave-ship.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Joseph_Mallord_William_Turner_-_Snow_Storm_-_Steam-Boat_off_a_Harbour''s_Mouth_-_WGA23178.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winslow_Homer_-_Breezing_Up_(A_Fair_Wind)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Au_Val_Saint-Nicolas_pr%C3%A8s_Dieppe,_matin_(1897)_Claude_Monet_(W1465).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_M%C3%A9diterran%C3%A9e,_temps_gris_(1888)_Claude_Monet_(W_1186).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Chevaux_%C3%A0_la_pointe_de_la_H%C3%A8ve_(1864)_Claude_Monet_(W_40).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Barques_de_p%C3%AAche.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Breakwater_at_Trouville,_Low_Tide_-_Google_Arts_%26_Culture.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Marine,_Le_Havre.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Mouth_of_the_Seine_-_1865.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Beach_at_Trouville.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Entrance_to_the_Port_of_Le_Havre.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_Harbour_of_Honfleur,_1866.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Coucher_de_soleil_%C3%A0_Pourville,_pleine_mer_(1882)_Claude_Monet_(W_771).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Falaise_de_Pourville_(1896)_de_Claude_Monet_(W_1422).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_PLAGE_%C3%80_TROUVILLE_(1870)_Claude_Monet_(W157).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Falaise_d''Amont_(1885)_Claude_Monet_(W_1010).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Mer_vue_des_falaises_(1881)_Claude_Monet_(W_648).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Golfe_Juan_(1888)_Claude_Monet_(W_1180).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Matin_temps_brumeux_Pourville_(1882)_Claude_Monet_-_Birmingham_Museum_of_Art_(W_711).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_fort_d''Antibes_(1888)_Claude_Monet_(W_1159).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Marine_Pourville_(1881)_Claude_Monet_-_Abbaye_de_Flaran_%E2%80%93_Coll._Simonow_(W662).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rivi%C3%A8re_de_Pourville,_mar%C3%A9e_basse_(1882)_Claude_Monet_(W_766).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sur_la_falaise,_au_Petit_Ailly_(1896)_Claude_Monet_(W1428).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%89tretat,_Falaise_d''Aval_(c._1885_)_Claude_Monet_(W_P_76).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Cityscape'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Terrasse_des_Caf%C3%A9s_an_der_Place_du_Forum_in_Arles_am_Abend1.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Caillebotte_-_Paris_Street%3B_Rainy_Day_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/View_of_Delft,_by_Johannes_Vermeer.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Camille_Pissarro_-_Boulevard_Montmartre_at_Night_-_c_1897_-_National_Gallery_UK.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Hiroshige,_Sudden_shower_over_Shin-%C5%8Chashi_bridge_and_Atake,_1857.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Johannes_Vermeer_-_Gezicht_op_huizen_in_Delft,_bekend_als_''Het_straatje''_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Canaletto_-_The_Grand_Canal_in_Venice_with_the_Palazzo_Corner_Ca''Grande_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Canaletto_-_The_Entrance_to_the_Grand_Canal,_Venice_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Houses_of_Parliament,_Sunset.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Saint-Lazare_Station_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Rouen_Cathedral,_Facade_(Sunset).JPG?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Camille_Pissarro_-_Boulevard_Montmartre,_Spring_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Brug_in_de_regen-_naar_Hiroshige_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Church_in_Auvers-sur-Oise,_View_from_the_Chevet_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_yellow_house_(''The_street'').jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_hill_of_Monmartre_-_Vincent_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Charing_Cross_Bridge_(1903)_Claude_Monet_(W_1549).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Cathedrale_de_Rouen_-_Beograd_museum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Le_Palais_Contarini_-_Nahmad_collection.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Vue_de_Rouen_-_Mus%C3%A9e_des_beaux-arts_de_Rouen.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Waterloo-Br%C3%BCcke_-_1903.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''Embarcad%C3%A8re_(1869_or_1871)_Claude_Monet_(W_138).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LE_BINNEN-AMSTEL,_AMSTERDAM_(1874)_Claude_Monet_(W_305).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Cath%C3%A9drale_dans_le_brouillard_(1894)_Claude_Monet_(W_1349).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La-gare-dArgenteuil_(1872)_Claude_Monet_-_Mus%C3%A9e_Tavet-Delacour_-_Pontoise_(W242).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Pont_Neuf_-_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Passerelle-%C3%A0-Zaandam_(1871)_Claude_Monet_-_Mus%C3%A9es_de_M%C3%A2con_(W191a).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/WATERLOO_BRIDGE_(1899-1901)_Claude_Monet_(W_1585).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Still Life & Flowers'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Irises-Vincent_van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_127.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Almond_blossom_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_C%C3%A9zanne_-_Still_Life_with_Apples_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Sunflowers_-_VGM_F458.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Mand_met_viooltjes_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Stilleven_met_kool_en_klompen_-_s0137V1962_-_Van_Gogh_Museum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Still_life_with_plaster_torso,_a_rose_and_two_novels_-_Vincent_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Vase_with_Cornflowers_and_Poppies_-_F280_JH2032.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Vase_mit_roten_und_wei%C3%9Fen_Nelken_auf_gelbem_Hintergrund.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Drei_Sonnenblumen_in_einer_Vase.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_128.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Branche_de_citronnier_(1884)_Claude_Monet_(W_923).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Citrons_sur_une_branche_(1884)_Claude_Monet_(W_888).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cl%C3%A9matites_(1887)_Claude_Monet_(W_1145).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Faisans,_b%C3%A9casses_et_perdrix_(1879)_Claude_Monet_(W_551).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Iris_(c._1914-1917)_Claude_Monet_(W1825).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Iris,_par_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vase_de_pivoines_(1882)_Claude_Monet_(W809).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'History'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Eug%C3%A8ne_Delacroix_-_Le_28_Juillet._La_Libert%C3%A9_guidant_le_peuple.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/JEAN_LOUIS_TH%C3%89ODORE_G%C3%89RICAULT_-_La_Balsa_de_la_Medusa_(Museo_del_Louvre,_1818-19).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albrecht_Altdorfer_-_Schlacht_bei_Issus_(Alte_Pinakothek,_M%C3%BCnchen)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Death_of_Marat_by_David.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%22The_School_of_Athens%22_by_Raffaello_Sanzio_da_Urbino.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/El_Tres_de_Mayo,_by_Francisco_de_Goya,_from_Prado_(cropped).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Velazquez-The_Surrender_of_Breda.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/San_Romano_Battle_(Paolo_Uccello,_London)_01.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_The_Coronation_of_Napoleon_(1805-1807).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_Oath_of_the_Horatii_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cole_Thomas_The_Course_of_Empire_Destruction_1836.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Emanuel_Leutze_(American,_Schw%C3%A4bisch_Gm%C3%BCnd_1816%E2%80%931868_Washington,_D.C.)_-_Washington_Crossing_the_Delaware_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Leon_Gerome_Pollice_Verso.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ilja_Jefimowitsch_Repin_-_Reply_of_the_Zaporozhian_Cossacks_-_Yorck.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Symbolic & Imaginary'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustav_Klimt_016.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edvard_Munch,_1893,_The_Scream,_oil,_tempera_and_pastel_on_cardboard,_91_x_73_cm,_National_Gallery_of_Norway.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gauguin_-_Where_Do_We_Come_From%3F_What_Are_We%3F_Where_Are_We_Going%3F_(1897-98).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_Le_R%C3%AAve_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Four_Seasons_by_Alfons_Mucha,_circa_1896.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Triumph_of_Death_by_Pieter_Bruegel_the_Elder.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giuseppe_Arcimboldo_-_Summer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giuseppe_Arcimboldo_-_Rudolf_II_of_Habsburg_as_Vertumnus_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Arnold_B%C3%B6cklin_-_Die_Toteninsel_III_(Alte_Nationalgalerie,_Berlin).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_La_Boh%C3%A9mienne_endormie_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau,_known_as_le_Douanier_-_The_Snake_Charmer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Klimt_-_Nine_Cartoons_for_the_Stoclet_Frieze-_Part_4,_Part_of_the_tree_of_life_(1910-11).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Head_of_a_skeleton_with_a_burning_cigarette_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Religious'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Garden_of_earthly_delights.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_The_Tower_of_Babel_(Vienna)_-_Google_Art_Project_-_edited.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Leonardo_da_Vinci_-_The_Last_Supper_high_res.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Michelangelo_-_Creation_of_Adam_(cropped).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/1602-3_Caravaggio,Supper_at_Emmaus_National_Gallery,_London.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bosch_-_Haywain_Triptych.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Lamgods_open.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Raphael_-_The_Sistine_Madonna_-_Google_Arts_%26_Culture.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Temptation_of_St_Anthony_(Bosch).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rubens,_Peter_Paul_-_Massacre_of_the_Innocents_-_Art_Gallery_of_Ontario.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_vision_apr%C3%A8s_le_sermon_(Paul_Gauguin).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Good_Samaritan,_1890_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Mythology & Literature'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sandro_Botticelli_-_La_nascita_di_Venere_-_Google_Art_Project_-_edited.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Botticelli-primavera.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Titian_-_Bacchus_and_Ariadne_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Everett_Millais_-_Ophelia_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L%27Embarquement_pour_Cyth%C3%A8re,_by_Antoine_Watteau,_from_C2RMF_retouched.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Tiziano_-_Venere_di_Urbino_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Nicolas_Poussin_-_Et_in_Arcadia_ego_(deuxi%C3%A8me_version).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Francisco_de_Goya,_Saturno_devorando_a_su_hijo_(1819-1823).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_William_Waterhouse_-_The_Lady_of_Shalott_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Waterhouse_Hylas_and_the_Nymphs_Manchester_Art_Gallery_1896.15_n2.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/William-Adolphe_Bouguereau_(1825-1905)_-_The_Birth_of_Venus_(1879).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Interior'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_De_slaapkamer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_The_Night_Caf%C3%A9_(1888).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_De_stoel_van_Gauguin_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_138.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Animals'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albrecht_D%C3%BCrer_-_Hare,_1502_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_Surprise!.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'type' AND c.name = 'Abstract'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Composition_VII_-_Wassily_Kandinsky,_GAC.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Claude Monet'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_Impression,_soleil_levant.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Woman_with_a_Parasol_-_Madame_Monet_and_Her_Son_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Magpie_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Water_Lilies_-_1906,_Ryerson.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Haystacks,_end_of_Summer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bridge_over_a_Pond_of_Water_Lilies_MET_DT1854.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Poppy_Field_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Houses_of_Parliament,_Sunset.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Saint-Lazare_Station_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Rouen_Cathedral,_Facade_(Sunset).JPG?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_The_Water-Lily_Pond_(National_Gallery,_London).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Alice_Hosched%C3%A9_au_jardin_(1881)_Claude_Monet_(W_680).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Au_Val_Saint-Nicolas_pr%C3%A8s_Dieppe,_matin_(1897)_Claude_Monet_(W1465).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Au_bord_du_fjord,_pr%C3%A8s_Christiania_(1895)_Claude_Monet_(W_1403).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Autoportret_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bassin_aux_nymph%C3%A9as,_les_rosiers_(1913)_Claude_Monet_(1781).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_M%C3%A9diterran%C3%A9e,_temps_gris_(1888)_Claude_Monet_(W_1186).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_Seine_en_automne_(1876)_Claude_Monet_(W_426).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bords_de_la_Seine_%C3%A0_Port-Villez_(1885)_Claude_Monet_(W_1004).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Branche_de_citronnier_(1884)_Claude_Monet_(W_923).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_d''avoine_et_de_coquelicots_(1890)_Claude_Monet_(W1256).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_d''iris_%C3%A0_Giverny_(1887)_Claude_Monet_(W_1138).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Champ_%C3%A0_Giverny_(1885)_Claude_Monet_(W_1124).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Charing_Cross_Bridge_(1903)_Claude_Monet_(W_1549).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Chemin_dans_le_brouillard_(1879)_Claude_Monet_(W_1130a).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Chevaux_%C3%A0_la_pointe_de_la_H%C3%A8ve_(1864)_Claude_Monet_(W_40).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Citrons_sur_une_branche_(1884)_Claude_Monet_(W_888).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_(French_-_Wheatstacks,_Snow_Effect,_Morning_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Argenteuil,_c._1872,_NGA_52186.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Barques_de_p%C3%AAche.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Bords_de_l''eau_(1874)_(W_329).png?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Breakwater_at_Trouville,_Low_Tide_-_Google_Arts_%26_Culture.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Cathedrale_de_Rouen_-_Beograd_museum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Champ_de_coquelicots_pr%C3%A8s_de_V%C3%A9theuil.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_La_Route_de_la_ferme_Saint-Sim%C3%A9on.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Le_D%C3%A9jeuner_sur_l''herbe_-_1866.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Le_Palais_Contarini_-_Nahmad_collection.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Les_peupliers_-_Dallas_museum_of_Art_(W_1304).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Marine,_Le_Havre.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Mouth_of_the_Seine_-_1865.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_M%C3%A9ditation._Madame_Monet_au_canap%C3%A9.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Poppy_Field_in_a_Hollow_near_Giverny_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Beach_at_Trouville.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_The_Entrance_to_the_Port_of_Le_Havre.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Vue_de_Rouen_-_Mus%C3%A9e_des_beaux-arts_de_Rouen.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_-_Waterloo-Br%C3%BCcke_-_1903.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_Les_canotiers_%C3%A0_Argenteuil_Nahmad_collection.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet_The_Bridge_at_Argenteuil.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Monet,_Harbour_of_Honfleur,_1866.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cl%C3%A9matites_(1887)_Claude_Monet_(W_1145).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Coucher_de_soleil_%C3%A0_Pourville,_pleine_mer_(1882)_Claude_Monet_(W_771).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cour_de_ferme_(1878)_Claude_Monet_(W_494).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Effet_de_printemps_%C3%A0_Giverny_(1890)_Claude_Monet_(W_1245).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Faisans,_b%C3%A9casses_et_perdrix_(1879)_Claude_Monet_(W_551).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Falaise_de_Pourville_(1896)_de_Claude_Monet_(W_1422).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Inondation_%C3%A0_Giverny_(1886)_Claude_Monet_(W_1058).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Iris_(c._1914-1917)_Claude_Monet_(W1825).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Japanese_Footbridge,_Giverny_(1895)_Claude_Monet_-_Philadelphia_Museum_of_Art_-_Inv.1993-151-2_(W_1419).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''ENTR%C3%89E_DE_GIVERNY_EN_HIVER_(1885)_Claude_Monet_(W_967).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''Embarcad%C3%A8re_(1869_or_1871)_Claude_Monet_(W_138).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/L''HIVER,_PR%C3%88S_DE_LAVACOURT_(1880)_Claude_Monet_(W_573).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_PLAGE_%C3%80_TROUVILLE_(1870)_Claude_Monet_(W157).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_ROUTE_DE_LA_FERME_SAINT-SIM%C3%89ON_EN_HIVER_(1867)_Claude_Monet_(W81).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LA_SEINE_%C3%80_BOUGIVAL_(1869)_Claude_Monet_(W143).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/LE_BINNEN-AMSTEL,_AMSTERDAM_(1874)_Claude_Monet_(W_305).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Cath%C3%A9drale_dans_le_brouillard_(1894)_Claude_Monet_(W_1349).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Chapelle_de_Notre-Dame-de-Gr%C3%A2ce,_Honfleur_(1864)_Claude_Monet_(W_35).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Falaise_d''Amont_(1885)_Claude_Monet_(W_1010).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Maison_%C3%A0_travers_les_roses_(c.1925-26)_Claude_Monet_(W1960).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Mer_vue_des_falaises_(1881)_Claude_Monet_(W_648).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Prairie_fleurie_(1885)_Claude_Monet_(W996).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Route_de_V%C3%A9theuil_(1880)_Claude_Monet_(W_584).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_au_Petit-Gennevilliers_(1872)_Claude_Monet_(W228).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_pr%C3%A8s_de_Giverny_(1888)_Claude_Monet_(W_1211).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_%C3%A0_Argenteuil_(1875)_Claude_Monet_(W_373).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_Seine_%C3%A0_Argenteuil_(1877)_Claude_Monet_(W_452).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_maison_dans_les_roses_(1925)_Claude_Monet_(W1953).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La-gare-dArgenteuil_(1872)_Claude_Monet_-_Mus%C3%A9e_Tavet-Delacour_-_Pontoise_(W242).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Chemin_d''Epinay,_effet_de_neige_(1876)_Claude_Monet_(W388).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Golfe_Juan_(1888)_Claude_Monet_(W_1180).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Matin_temps_brumeux_Pourville_(1882)_Claude_Monet_-_Birmingham_Museum_of_Art_(W_711).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Pont_Neuf_-_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Saule_(1885)_Claude_Monet_(W_983).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_fort_d''Antibes_(1888)_Claude_Monet_(W_1159).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Iris,_par_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Nymph%C3%A9as_(1918)_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Peupliers_%C3%A0_Giverny_(1887)_Claude_Monet_(W_1156).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Marine_Pourville_(1881)_Claude_Monet_-_Abbaye_de_Flaran_%E2%80%93_Coll._Simonow_(W662).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Matin%C3%A9e_sur_la_Seine_(1896)_Claude_Monet_(W1436).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Passerelle-%C3%A0-Zaandam_(1871)_Claude_Monet_-_Mus%C3%A9es_de_M%C3%A2con_(W191a).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paysage_%C3%A0_Port-Villez_(1885)_Claude_Monet_(W_1003).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Poirier_en_fleurs_(1885)_Claude_Monet_(W_988).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Portrait_d''Andr%C3%A9_Lauvray_(1880)_Claude_Monet_(W_620).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Portrait_de_L%C3%A9on_Monet,_1874,_Claude_Monet.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Prairie,_ciel_nuageux_(1890)_Claude_Monet_(W1246).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/P%C3%A9niches_%C3%A0_Asni%C3%A8res_(1873)_Claude_Monet_(W_270).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/ROUTE_DE_GIVERNY_EN_HIVER_(1885)_Claude_Monet_(W_968).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rivi%C3%A8re_de_Pourville,_mar%C3%A9e_basse_(1882)_Claude_Monet_(W_766).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sur_la_falaise,_au_Petit_Ailly_(1896)_Claude_Monet_(W1428).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vase_de_pivoines_(1882)_Claude_Monet_(W809).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Voilier_sur_le_petit_bras_de_la_Seine,_Argenteuil_(1872)_Claude_Monet_(W_200).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vue_d''Argenteuil_(1872)_Claude_Monet_(W_235).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/WATERLOO_BRIDGE_(1899-1901)_Claude_Monet_(W_1585).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%80_travers_les_Arbres,_%C3%8Ele_de_la_Grande_Jatte_(1878)_Claude_Monet_(W458).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%89tretat,_Falaise_d''Aval_(c._1885_)_Claude_Monet_(W_P_76).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%C3%89tude_de_joncs_(1876)_Claude_Monet_(W_430).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Vincent van Gogh'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Starry_Night_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Terrasse_des_Caf%C3%A9s_an_der_Place_du_Forum_in_Arles_am_Abend1.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Irises-Vincent_van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_127.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_De_slaapkamer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Almond_blossom_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheatfield_with_crows_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheat_Field_with_Cypresses_(National_Gallery_version).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-Portrait_-_Google_Art_Project_(454045).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Olive_Trees_-_Google_Art_Project_(Minneapolis_Institute_of_Arts).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_The_Night_Caf%C3%A9_(1888).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_potato_eaters_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Sunflowers_-_VGM_F458.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheatfield_under_thunderclouds_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Bloeiende_pruimenboomgaard-_naar_Hiroshige_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Brug_in_de_regen-_naar_Hiroshige_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_la_courtisane.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Farming_Village_at_Twilight,_1884_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_De_stoel_van_Gauguin_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_138.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Head_of_a_skeleton_with_a_burning_cigarette_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Mand_met_viooltjes_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Stilleven_met_kool_en_klompen_-_s0137V1962_-_Van_Gogh_Museum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sunset_at_Montmajour_1888_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Enclosed_Field_with_Ploughman_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Farmhouse_in_Provence,_1888,_Vincent_van_Gogh,_NGA.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Pink_peach_trees_(''Souvenir_de_Mauve'')_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Bl%C3%BChender_Obstgarten3.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Thatched_Cottages_at_Cordeville,_1890_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Church_in_Auvers-sur-Oise,_View_from_the_Chevet_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Noon,_rest_from_work_-_Van_Gogh.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Plain_at_Auvers_with_rain_clouds_-_Vincent_Van_Gogh_(unframed).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Girl_in_White_by_Vincent_Van_Gogh_-_NGA.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Green_Field_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Houses_at_Auvers_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Il_giardiniere_(Vincent_Van_Gogh).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Adeline_Ravoux,_by_Vincent_van_Gogh,_Cleveland_Museum_of_Art,_1958.31.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Dr_Paul_Gachet_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Marguerite_Gachet_am_Klavier.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh%E2%80%93Portrait_of_Augustine_Roulin.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Paul_Gauguin_(Man_in_a_Red_Beret).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_self-portrait_dedicated_to_Gauguin.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-Portrait_with_Bandaged_Ear_1889_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_Self-Portrait_with_Grey_Felt_Hat_1886-87_Rijksmuseum.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Self-portrait_with_pipe_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Good_Samaritan,_1890_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Two_Poplars_in_the_Alpilles_near_Saint-R%C3%A9my,_by_Vincent_Van_Gogh,_Cleveland_Museum_of_Art,_1958.32.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_Sower_-_c._17-28_June_1888.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_The_yellow_house_(''The_street'').jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Road_with_Cypress_and_Star_-_c._12-15_May_1890.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Passeio_ao_Crep%C3%BAsculo.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Still_life_with_plaster_torso,_a_rose_and_two_novels_-_Vincent_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Vase_with_Cornflowers_and_Poppies_-_F280_JH2032.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Vase_mit_roten_und_wei%C3%9Fen_Nelken_auf_gelbem_Hintergrund.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Gogh_-_Drei_Sonnenblumen_in_einer_Vase.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_Willem_van_Gogh_128.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_hill_of_Monmartre_-_Vincent_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_-_Wheat_Fields_with_Reaper,_Auvers_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ernte_in_der_Prov%C3%A9nce.jpeg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winter_(The_Vicarage_Garden_under_Snow)_-_Van_Gogh.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Vincent_van_Gogh_Cypresses_1889.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Pieter Bruegel the Elder'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Hunters_in_the_Snow_(Winter)_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_The_Tower_of_Babel_(Vienna)_-_Google_Art_Project_-_edited.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder-_The_Harvesters_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Brueghel_the_Elder_-_The_Dutch_Proverbs_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Peasant_Wedding_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_the_Elder_-_Children%E2%80%99s_Games_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pieter_Bruegel_d._%C3%84._066.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Triumph_of_Death_by_Pieter_Bruegel_the_Elder.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Caspar David Friedrich'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Wanderer_above_the_sea_of_fog.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Das_Eismeer_-_Hamburger_Kunsthalle_-_02.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich%27s_Chalk_Cliffs_on_R%C3%BCgen.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Friedrich_-_Two_Men_Contemplating_the_Moon.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Caspar_David_Friedrich_-_Abtei_im_Eichwald_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Johannes Vermeer'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/1665_Girl_with_a_Pearl_Earring.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Johannes_Vermeer_-_Het_melkmeisje_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/View_of_Delft,_by_Johannes_Vermeer.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jan_Vermeer_-_The_Art_of_Painting_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Johannes_Vermeer_-_Gezicht_op_huizen_in_Delft,_bekend_als_''Het_straatje''_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Georges Seurat'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/A_Sunday_on_La_Grande_Jatte,_Georges_Seurat,_1884.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Baigneurs_a_Asnieres.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Georges_Seurat,_Circus_Sideshow,_1887%E2%80%9388.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Georges_Seurat_-_Le_Chahut_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Henri Rousseau'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_Le_R%C3%AAve_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_Surprise!.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau_-_La_Boh%C3%A9mienne_endormie_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_Rousseau,_known_as_le_Douanier_-_The_Snake_Charmer_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'J. M. W. Turner'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Turner,_J._M._W._-_The_Fighting_T%C3%A9m%C3%A9raire_tugged_to_her_last_Berth_to_be_broken.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Turner_-_Rain,_Steam_and_Speed_-_National_Gallery_file.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Slave-ship.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Joseph_Mallord_William_Turner_-_Snow_Storm_-_Steam-Boat_off_a_Harbour''s_Mouth_-_WGA23178.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jacques-Louis David'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Death_of_Marat_by_David.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_The_Coronation_of_Napoleon_(1805-1807).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_Oath_of_the_Horatii_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacques-Louis_David_-_The_Emperor_Napoleon_in_His_Study_at_the_Tuileries_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Rembrandt'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Night_Watch_-_HD.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_van_Rijn_-_Self-Portrait_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_-_The_Anatomy_Lesson_of_Dr_Nicolaes_Tulp.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rembrandt_Harmensz._van_Rijn_-_Portret_van_een_paar_als_oudtestamentische_figuren,_genaamd_''Het_Joodse_bruidje''_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Albert Bierstadt'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Bierstadt_-_The_Rocky_Mountains,_Lander%27s_Peak.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albert_Bierstadt_-_Among_the_Sierra_Nevada,_California_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bierstadt_Albert_Merced_River_Yosemite_Valley.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Gustav Klimt'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustav_Klimt_016.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustav_Klimt_-_Portr%C3%A4t_der_Adele_Bloch-Bauer_I_(1907).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Klimt_-_Nine_Cartoons_for_the_Stoclet_Frieze-_Part_4,_Part_of_the_tree_of_life_(1910-11).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Hieronymus Bosch'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Garden_of_earthly_delights.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Bosch_-_Haywain_Triptych.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/The_Temptation_of_St_Anthony_(Bosch).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Hiroshige'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Hiroshige,_Sudden_shower_over_Shin-%C5%8Chashi_bridge_and_Atake,_1857.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ando_Hiroshige_-_Plum_Garden,_Kameido_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/%E6%9D%B1%E6%B5%B7%E9%81%93%E4%BA%94%E5%8D%81%E4%B8%89%E6%AC%A1%E4%B9%8B%E5%86%85_%E8%92%B2%E5%8E%9F_%E5%A4%9C%E3%81%AE%E9%9B%AA-Evening_Snow_at_Kanbara,_from_the_series_%22Fifty-three_Stations_of_the_T%C5%8Dkaid%C5%8D%22_MET_DP109333.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'John Singer Sargent'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Singer_Sargent_-_Carnation,_Lily,_Lily,_Rose_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Madame_X_(Madame_Pierre_Gautreau),_John_Singer_Sargent,_1884_(unfree_frame_crop).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Singer_Sargent_-_El_Jaleo.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Leonardo da Vinci'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Mona_Lisa,_by_Leonardo_da_Vinci,_from_C2RMF_retouched.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Leonardo_da_Vinci_-_The_Last_Supper_high_res.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Lady_with_an_Ermine_-_Leonardo_da_Vinci_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Paul Cézanne'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_C%C3%A9zanne_-_Still_Life_with_Apples_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Les_Joueurs_de_cartes,_par_Paul_C%C3%A9zanne.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_C%C3%A9zanne_-_Mont_Sainte-Victoire_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Paul Gauguin'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gauguin_-_Where_Do_We_Come_From%3F_What_Are_We%3F_Where_Are_We_Going%3F_(1897-98).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_Gauguin_056.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/La_vision_apr%C3%A8s_le_sermon_(Paul_Gauguin).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Pierre-Auguste Renoir'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir_-_Luncheon_of_the_Boating_Party_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir,_Le_Moulin_de_la_Galette.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Pierre-Auguste_Renoir_-_Two_Sisters_(On_the_Terrace)_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Édouard Manet'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet_-_Luncheon_on_the_Grass_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet,_A_Bar_at_the_Folies-Berg%C3%A8re.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edouard_Manet_-_Olympia_-_Google_Art_Project_3.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Albrecht Dürer'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albrecht_D%C3%BCrer_-_Hare,_1502_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/D%C3%BCrer_-_Selbstbildnis_im_Pelzrock_-_im_Rahmen.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Camille Pissarro'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Camille_Pissarro_-_Boulevard_Montmartre_at_Night_-_c_1897_-_National_Gallery_UK.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Camille_Pissarro_-_Boulevard_Montmartre,_Spring_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Canaletto'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Canaletto_-_The_Grand_Canal_in_Venice_with_the_Palazzo_Corner_Ca''Grande_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Canaletto_-_The_Entrance_to_the_Grand_Canal,_Venice_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Diego Velázquez'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Las_Meninas,_by_Diego_Vel%C3%A1zquez,_from_Prado_in_Google_Earth.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Velazquez-The_Surrender_of_Breda.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Edgar Degas'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edgar_Degas_-_The_Ballet_Class_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edgar_Degas_-_Blue_Dancers_(1898_Pushkin_Museum).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Francisco Goya'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/El_Tres_de_Mayo,_by_Francisco_de_Goya,_from_Prado_(cropped).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Francisco_de_Goya,_Saturno_devorando_a_su_hijo_(1819-1823).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Giuseppe Arcimboldo'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giuseppe_Arcimboldo_-_Summer_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giuseppe_Arcimboldo_-_Rudolf_II_of_Habsburg_as_Vertumnus_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Gustave Caillebotte'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Caillebotte_-_Paris_Street%3B_Rainy_Day_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Caillebotte-Floor-scrapers_(1876).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Hokusai'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Tsunami_by_hokusai_19th_century.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Katsushika_Hokusai_-_Fine_Wind,_Clear_Morning_(Gaif%C5%AB_kaisei)_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Ilya Repin'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ilya_Repin_-_Barge_Haulers_on_the_Volga_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Ilja_Jefimowitsch_Repin_-_Reply_of_the_Zaporozhian_Cossacks_-_Yorck.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'James McNeill Whistler'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Whistlers_Mother_high_res.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Whistler-Nocturne_in_black_and_gold.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jan van Eyck'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Van_Eyck_-_Arnolfini_Portrait.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Lamgods_open.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'John Constable'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Constable_The_Hay_Wain.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Constable_-_Wivenhoe_Park,_Essex_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'John William Waterhouse'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_William_Waterhouse_-_The_Lady_of_Shalott_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Waterhouse_Hylas_and_the_Nymphs_Manchester_Art_Gallery_1896.15_n2.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Raphael'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/%22The_School_of_Athens%22_by_Raffaello_Sanzio_da_Urbino.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Raphael_-_The_Sistine_Madonna_-_Google_Arts_%26_Culture.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Sandro Botticelli'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Sandro_Botticelli_-_La_nascita_di_Venere_-_Google_Art_Project_-_edited.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Botticelli-primavera.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Thomas Cole'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cole_Thomas_The_Oxbow_(The_Connecticut_River_near_Northampton_1836).jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Cole_Thomas_The_Course_of_Empire_Destruction_1836.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Titian'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Titian_-_Bacchus_and_Ariadne_-_Google_Art_Project.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Tiziano_-_Venere_di_Urbino_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Winslow Homer'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winslow_Homer_-_The_Gulf_Stream_-_Metropolitan_Museum_of_Art.jpg?width=2560',
  'https://commons.wikimedia.org/wiki/Special:FilePath/Winslow_Homer_-_Breezing_Up_(A_Fair_Wind)_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Albrecht Altdorfer'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Albrecht_Altdorfer_-_Schlacht_bei_Issus_(Alte_Pinakothek,_M%C3%BCnchen)_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Alphonse Mucha'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Four_Seasons_by_Alfons_Mucha,_circa_1896.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Antoine Watteau'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/L%27Embarquement_pour_Cyth%C3%A8re,_by_Antoine_Watteau,_from_C2RMF_retouched.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Arkhip Kuindzhi'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Kuindzhi_Moonlit_night_on_the_Dnieper_1880_grm_x2.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Arnold Böcklin'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Arnold_B%C3%B6cklin_-_Die_Toteninsel_III_(Alte_Nationalgalerie,_Berlin).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Berthe Morisot'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Berthe_Morisot_-_The_Cradle_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Caravaggio'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/1602-3_Caravaggio,Supper_at_Emmaus_National_Gallery,_London.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Claude Lorrain'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Claude_Lorrain_-_Seaport_with_the_Embarkation_of_the_Queen_of_Sheba_-_WGA05002.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Edvard Munch'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Edvard_Munch,_1893,_The_Scream,_oil,_tempera_and_pastel_on_cardboard,_91_x_73_cm,_National_Gallery_of_Norway.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Emanuel Leutze'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Emanuel_Leutze_(American,_Schw%C3%A4bisch_Gm%C3%BCnd_1816%E2%80%931868_Washington,_D.C.)_-_Washington_Crossing_the_Delaware_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Eugène Delacroix'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Eug%C3%A8ne_Delacroix_-_Le_28_Juillet._La_Libert%C3%A9_guidant_le_peuple.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Frederic Edwin Church'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Church_Heart_of_the_Andes.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Georges de La Tour'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Le_Tricheur_%C3%A0_l''as_de_carreau_-_Georges_de_La_Tour_-_Mus%C3%A9e_du_Louvre_Peintures_RF_1972_8.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Giorgione'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Giorgione_-_The_Tempest.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Gustave Courbet'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Gustave_Courbet_-_Le_D%C3%A9sesp%C3%A9r%C3%A9_(1843).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Hans Holbein the Younger'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Hans_Holbein_the_Younger_-_The_Ambassadors_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Henri de Toulouse-Lautrec'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Henri_de_Toulouse-Lautrec_-_At_the_Moulin_Rouge_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Ivan Aivazovsky'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Aivazovsky,_Ivan_-_The_Ninth_Wave.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Ivan Shishkin'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Shishkin,_Ivan_-_Morning_in_a_Pine_Forest.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jacob van Ruisdael'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jacob_Isaackszoon_van_Ruisdael_-_The_Jewish_Cemetery_(1654_or_1655).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jean-Auguste-Dominique Ingres'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean_Auguste_Dominique_Ingres,_La_Grande_Odalisque,_1814.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jean-François Millet'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Fran%C3%A7ois_Millet_-_Gleaners_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jean-Honoré Fragonard'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Honor%C3%A9_Fragonard_-_The_Swing_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Jean-Léon Gérôme'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Jean-Leon_Gerome_Pollice_Verso.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Joaquín Sorolla'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Joaqu%C3%ADn_Sorolla_y_Bastida_-_Strolling_along_the_Seashore_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'John Everett Millais'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/John_Everett_Millais_-_Ophelia_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Joseph Wright of Derby'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/An_Experiment_on_a_Bird_in_an_Air_Pump_by_Joseph_Wright_of_Derby,_1768.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Mary Cassatt'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Mary_Cassatt_-_The_Child%27s_Bath_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Michelangelo'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Michelangelo_-_Creation_of_Adam_(cropped).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Nicolas Poussin'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Nicolas_Poussin_-_Et_in_Arcadia_ego_(deuxi%C3%A8me_version).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Paolo Uccello'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/San_Romano_Battle_(Paolo_Uccello,_London)_01.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Paul Signac'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Paul_Signac_-_The_Port_of_Saint-Tropez_-_Google_Art_Project.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Peter Paul Rubens'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Rubens,_Peter_Paul_-_Massacre_of_the_Innocents_-_Art_Gallery_of_Ontario.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Thomas Gainsborough'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Thomas_Gainsborough_-_The_Blue_Boy_(1770).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Théodore Géricault'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/JEAN_LOUIS_TH%C3%89ODORE_G%C3%89RICAULT_-_La_Balsa_de_la_Medusa_(Museo_del_Louvre,_1818-19).jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'Wassily Kandinsky'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/Composition_VII_-_Wassily_Kandinsky,_GAC.jpg?width=2560'
);

INSERT OR IGNORE INTO schedule_categories (schedule_id, category_id)
SELECT s.rowid, c.id FROM schedules s JOIN categories c ON c.kind = 'painter' AND c.name = 'William-Adolphe Bouguereau'
WHERE s.url IN (
  'https://commons.wikimedia.org/wiki/Special:FilePath/William-Adolphe_Bouguereau_(1825-1905)_-_The_Birth_of_Venus_(1879).jpg?width=2560'
);
