(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 - person
            city0 city1 city2 city3 city4 city5 city6 city7 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 1)
         (= (citythreat city2) 7)
         (= (citythreat city3) 3)
         (= (citythreat city4) 0)
         (= (citythreat city5) 3)
         (= (citythreat city6) 10)
         (= (citythreat city7) 0)
         
; city1
         (= (timeTerre city0 city1) 133)
         (route city0 city1)
         (= (timeTerre city1 city0) 133)
         (route city1 city0)
         (= (timeTerre city7 city1) 218)
         (route city7 city1)
         (= (timeTerre city1 city7) 218)
         (route city1 city7)
         (= (timeTerre city1 city2) 107)
         (route city1 city2)
         (= (timeTerre city1 city3) 47)
         (route city1 city3)
         (= (timeTerre city1 city4) 195)
         (route city1 city4)
         (= (timeTerre city1 city5) 234)
         (route city1 city5)
         (= (timeTerre city1 city6) 160)
         (route city1 city6)
         
; city2
         (= (timeTerre city0 city2) 218)
         (route city0 city2)
         (= (timeTerre city2 city0) 218)
         (route city2 city0)
         (= (timeTerre city7 city2) 279)
         (route city7 city2)
         (= (timeTerre city2 city7) 279)
         (route city2 city7)
         (= (timeTerre city2 city1) 107)
         (route city2 city1)
         (= (timeTerre city2 city3) 60)
         (route city2 city3)
         (= (timeTerre city2 city4) 302)
         (route city2 city4)
         (= (timeTerre city2 city5) 341)
         (route city2 city5)
         (= (timeTerre city2 city6) 53)
         (route city2 city6)
         
; city3
         (= (timeTerre city0 city3) 167)
         (route city0 city3)
         (= (timeTerre city3 city0) 167)
         (route city3 city0)
         (= (timeTerre city7 city3) 241)
         (route city7 city3)
         (= (timeTerre city3 city7) 241)
         (route city3 city7)
         (= (timeTerre city3 city1) 47)
         (route city3 city1)
         (= (timeTerre city3 city2) 60)
         (route city3 city2)
         (= (timeTerre city3 city4) 242)
         (route city3 city4)
         (= (timeTerre city3 city5) 281)
         (route city3 city5)
         (= (timeTerre city3 city6) 113)
         (route city3 city6)
         
; city4
         (= (timeTerre city0 city4) 147)
         (route city0 city4)
         (= (timeTerre city4 city0) 147)
         (route city4 city0)
         (= (timeTerre city7 city4) 227)
         (route city7 city4)
         (= (timeTerre city4 city7) 227)
         (route city4 city7)
         (= (timeTerre city4 city1) 195)
         (route city4 city1)
         (= (timeTerre city4 city2) 302)
         (route city4 city2)
         (= (timeTerre city4 city3) 242)
         (route city4 city3)
         (= (timeTerre city4 city5) 39)
         (route city4 city5)
         (= (timeTerre city4 city6) 355)
         (route city4 city6)
         
; city5
         (= (timeTerre city0 city5) 178)
         (route city0 city5)
         (= (timeTerre city5 city0) 178)
         (route city5 city0)
         (= (timeTerre city7 city5) 248)
         (route city7 city5)
         (= (timeTerre city5 city7) 248)
         (route city5 city7)
         (= (timeTerre city5 city1) 234)
         (route city5 city1)
         (= (timeTerre city5 city2) 341)
         (route city5 city2)
         (= (timeTerre city5 city3) 281)
         (route city5 city3)
         (= (timeTerre city5 city4) 39)
         (route city5 city4)
         (= (timeTerre city5 city6) 394)
         (route city5 city6)
         
; city6
         (= (timeTerre city0 city6) 266)
         (route city0 city6)
         (= (timeTerre city6 city0) 266)
         (route city6 city0)
         (= (timeTerre city7 city6) 318)
         (route city7 city6)
         (= (timeTerre city6 city7) 318)
         (route city6 city7)
         (= (timeTerre city6 city1) 160)
         (route city6 city1)
         (= (timeTerre city6 city2) 53)
         (route city6 city2)
         (= (timeTerre city6 city3) 113)
         (route city6 city3)
         (= (timeTerre city6 city4) 355)
         (route city6 city4)
         (= (timeTerre city6 city5) 394)
         (route city6 city5)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         
)
(:goal (and 
         (at person1 city7)
         (at person2 city7)
         (at person3 city7)
         (at plane1 city7)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 133 218 167 147 178 266 
; Durations (C_G side) : 
; 218 279 241 227 248 318 
; Costs : 
; 1 7 3 0 3 10 
; Central flights : 
; 0 107 47 195 234 160 
; 107 0 60 302 341 53 
; 47 60 0 242 281 113 
; 195 302 242 0 39 355 
; 234 341 281 39 0 394 
; 160 53 113 355 394 0 