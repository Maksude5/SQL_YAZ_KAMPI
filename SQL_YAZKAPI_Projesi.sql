
-- Online Alışveriş Platformu Veritabanı


-- 1. Mevcut tabloları sil (tekrar çalıştırma için güvenli)
IF OBJECT_ID('Siparis_Detay', 'U') IS NOT NULL DROP TABLE Siparis_Detay;
IF OBJECT_ID('Siparis', 'U') IS NOT NULL DROP TABLE Siparis;
IF OBJECT_ID('Urun', 'U') IS NOT NULL DROP TABLE Urun;
IF OBJECT_ID('Satici', 'U') IS NOT NULL DROP TABLE Satici;
IF OBJECT_ID('Kategori', 'U') IS NOT NULL DROP TABLE Kategori;
IF OBJECT_ID('Musteri', 'U') IS NOT NULL DROP TABLE Musteri;
GO

-- 2. Tablolar
CREATE TABLE Musteri (
    id INT PRIMARY KEY IDENTITY(1,1),
    ad NVARCHAR(50) NOT NULL,
    soyad NVARCHAR(50) NOT NULL,
    email NVARCHAR(100) NOT NULL UNIQUE,
    sehir NVARCHAR(50),
    kayit_tarihi DATE
);

CREATE TABLE Kategori (
    id INT PRIMARY KEY IDENTITY(1,1),
    ad NVARCHAR(50) NOT NULL
);

CREATE TABLE Satici (
    id INT PRIMARY KEY IDENTITY(1,1),
    ad NVARCHAR(100) NOT NULL,
    adres NVARCHAR(150) NOT NULL
);

CREATE TABLE Urun (
    id INT PRIMARY KEY IDENTITY(1,1),
    ad NVARCHAR(100),
    fiyat DECIMAL(10,2),
    stok INT,
    kategori_id INT FOREIGN KEY REFERENCES Kategori(id),
    satici_id INT FOREIGN KEY REFERENCES Satici(id)
);

CREATE TABLE Siparis (
    id INT PRIMARY KEY IDENTITY(1,1),
    musteri_id INT FOREIGN KEY REFERENCES Musteri(id),
    tarih DATE DEFAULT GETDATE(),
    toplam_tutar DECIMAL(10,2) DEFAULT 0,
    odeme_turu NVARCHAR(50)
);

CREATE TABLE Siparis_Detay (
    id INT PRIMARY KEY IDENTITY(1,1),
    siparis_id INT FOREIGN KEY REFERENCES Siparis(id),
    urun_id INT FOREIGN KEY REFERENCES Urun(id),
    adet INT,
    fiyat DECIMAL(10,2)
);

-- 3. TRIGGER: Siparis_Detay eklenince/güncellenince/silinince Siparis.toplam_tutar otomatik hesaplanır
CREATE TRIGGER trg_SiparisDetay_ToplamTutar
ON Siparis_Detay
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE s
    SET toplam_tutar = (
        SELECT SUM(adet * fiyat)
        FROM Siparis_Detay sd
        WHERE sd.siparis_id = s.id
    )
    FROM Siparis s
    WHERE s.id IN (
        SELECT DISTINCT siparis_id FROM inserted
        UNION
        SELECT DISTINCT siparis_id FROM deleted
    );
END;
GO

-- 4. Örnek Veriler
INSERT INTO Musteri (ad, soyad, email, sehir, kayit_tarihi)
VALUES 
('Ahmet', 'Yılmaz', 'ahmet@gmail.com', 'İstanbul', '2023-01-15'),
('Ayşe', 'Demir', 'ayse@hotmail.com', 'Ankara', '2023-02-10'),
('Mehmet', 'Kara', 'mehmet@gmail.com', 'İzmir', '2023-03-12');

INSERT INTO Kategori (ad) VALUES ('Elektronik'), ('Giyim'), ('Ev Ürünü');

INSERT INTO Satici (ad, adres)
VALUES ('TeknoMarket', 'İstanbul'), ('ModaDünyası', 'Ankara'), ('Evdekor', 'İzmir');

INSERT INTO Urun (ad, fiyat, stok, kategori_id, satici_id)
VALUES 
('Telefon', 15000, 10, 1, 1),
('Laptop', 25000, 5, 1, 1),
('Tişört', 250, 50, 2, 2),
('Koltuk', 5000, 3, 3, 3);

 
INSERT INTO Siparis (musteri_id, tarih, odeme_turu)
VALUES 
(1, '2024-01-10', 'Kredi Kartı'),
(2, '2024-02-14', 'Nakit');


INSERT INTO Siparis_Detay (siparis_id, urun_id, adet, fiyat)
VALUES 
(1, 1, 1, 15000),
(1, 3, 1, 250), 
(2, 4, 1, 5000); 



-- 1. Siparişlerde müşteri bilgisi + ürün bilgisi + satıcı bilgisi
SELECT 
    m.ad AS MusteriAd,
    m.soyad AS MusteriSoyad,
    u.ad AS UrunAd,
    s.ad AS SaticiAd,
    sp.tarih AS SiparisTarihi,
    sd.adet,
    sd.fiyat,
    sp.toplam_tutar
FROM Siparis_Detay sd
INNER JOIN Siparis sp ON sd.siparis_id = sp.id
INNER JOIN Musteri m ON sp.musteri_id = m.id
INNER JOIN Urun u ON sd.urun_id = u.id
INNER JOIN Satici s ON u.satici_id = s.id;

-- 2. En çok satılan ürünler
SELECT 
    u.ad AS UrunAd,
    SUM(sd.adet) AS ToplamAdet
FROM Siparis_Detay sd
INNER JOIN Urun u ON sd.urun_id = u.id
GROUP BY u.ad
ORDER BY ToplamAdet DESC;

-- 3. En yüksek cirosu olan satıcılar
SELECT 
    s.ad AS SaticiAd,
    SUM(sd.fiyat * sd.adet) AS ToplamCiro
FROM Siparis_Detay sd
INNER JOIN Urun u ON sd.urun_id = u.id
INNER JOIN Satici s ON u.satici_id = s.id
GROUP BY s.ad
ORDER BY ToplamCiro DESC;

-- 4. Kategori bazlı toplam satışlar
SELECT 
    k.ad AS KategoriAd,
    SUM(sd.fiyat * sd.adet) AS ToplamSatis
FROM Siparis_Detay sd
INNER JOIN Urun u ON sd.urun_id = u.id
INNER JOIN Kategori k ON u.kategori_id = k.id
GROUP BY k.ad;

-- 5. Aylara göre sipariş sayısı
SELECT 
    FORMAT(tarih, 'yyyy-MM') AS Ay,
    COUNT(*) AS SiparisSayisi
FROM Siparis
GROUP BY FORMAT(tarih, 'yyyy-MM')
ORDER BY Ay;
