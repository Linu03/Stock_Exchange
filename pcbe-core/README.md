# [PCBE Project]

Ghid rapid pentru configurarea și rularea proiectului.

## 📋 Cerințe Preliminare

Asigură-te că ai instalate:

* **Java 17 (JDK)**
* **Docker & Docker Compose**
* **Git**

---

## 💻 Dezvoltare Locală (Recomandat)

Pentru a dezvolta eficient (cu debugging și restart rapid), rulăm **doar baza de date** în Docker și **backend-ul** direct pe mașina locală (Terminal sau IntelliJ).

### 1. Pornește Baza de Date

Rulează doar serviciul de PostgreSQL din docker-compose:

```bash
docker-compose up -d postgres
```

Baza de date va fi accesibilă la `localhost:5432`.

### 2. Pornește Backend-ul

Rulează aplicația Spring Boot din terminal (sau din IDE):

**Linux/Mac:**

```bash
./gradlew bootRun
```

**Windows:**

```bash
gradlew.bat bootRun
```

> **Important:** Asigură-te că în `src/main/resources/application.properties`, host-ul bazei de date este setat pe `localhost` (nu pe numele containerului):

```
spring.datasource.url=jdbc:postgresql://localhost:5432/pcbe_core
```

---

## 🚀 Pornire Full (Docker)

Metoda pentru a verifica cum rulează aplicația împachetată final (nu pentru development activ).

Construiește și pornește totul:

```bash
docker-compose up --build
```

Oprește totul:

```bash
docker-compose down
```

---

## 🛠️ Comenzi Utile (Gradle)

Rulează Testele:

```bash
./gradlew test
```

Verifică Stilul Codului (Lint):

```bash
./gradlew checkstyleMain
```

Curăță proiectul:

```bash
./gradlew clean
```

---

## 🤝 Cum Lucrăm (Git Flow)

Nu lucra niciodată direct pe `main`.

Creează un branch nou pentru fiecare task:

```bash
git checkout -b feature/numele-tau-task
```

Fă commit și push.

Deschide un **Merge Request (MR)** în GitLab către `main`.

> **Notă:** Pipeline-ul CI (Lint, Test, Build) trebuie să treacă pentru a putea face merge.
