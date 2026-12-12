(define (problem MULTIZENO-A)
  (:domain  multi-zeno-travel)
  (:objects plane1 - aircraft
            person1 person2 person3 person4 person5 person6 person7 person8 person9 person10 person11 person12 - person
            city0 city1 city2 city3 city4 city5 - city)
  (:init (= (total-cost) 0)
         (= (citythreat city0) 0)
         (= (citythreat city1) 778)
         (= (citythreat city2) 289)
         (= (citythreat city3) 476)
         (= (citythreat city4) 334)
         (= (citythreat city5) 0)
         
; city1
         (= (timeTerre city0 city1) 20)
         (route city0 city1)
         (= (timeTerre city1 city0) 20)
         (route city1 city0)
         (= (timeTerre city5 city1) 10)
         (route city5 city1)
         (= (timeTerre city1 city5) 10)
         (route city1 city5)
         (= (timeTerre city1 city2) 14)
         (route city1 city2)
         (= (timeTerre city1 city3) 6)
         (route city1 city3)
         (= (timeTerre city1 city4) 7)
         (route city1 city4)
         
; city2
         (= (timeTerre city0 city2) 11)
         (route city0 city2)
         (= (timeTerre city2 city0) 11)
         (route city2 city0)
         (= (timeTerre city5 city2) 24)
         (route city5 city2)
         (= (timeTerre city2 city5) 24)
         (route city2 city5)
         (= (timeTerre city2 city1) 14)
         (route city2 city1)
         (= (timeTerre city2 city3) 8)
         (route city2 city3)
         (= (timeTerre city2 city4) 16)
         (route city2 city4)
         
; city3
         (= (timeTerre city0 city3) 15)
         (route city0 city3)
         (= (timeTerre city3 city0) 15)
         (route city3 city0)
         (= (timeTerre city5 city3) 16)
         (route city5 city3)
         (= (timeTerre city3 city5) 16)
         (route city3 city5)
         (= (timeTerre city3 city1) 6)
         (route city3 city1)
         (= (timeTerre city3 city2) 8)
         (route city3 city2)
         (= (timeTerre city3 city4) 10)
         (route city3 city4)
         
; city4
         (= (timeTerre city0 city4) 18)
         (route city0 city4)
         (= (timeTerre city4 city0) 18)
         (route city4 city0)
         (= (timeTerre city5 city4) 13)
         (route city5 city4)
         (= (timeTerre city4 city5) 13)
         (route city4 city5)
         (= (timeTerre city4 city1) 7)
         (route city4 city1)
         (= (timeTerre city4 city2) 16)
         (route city4 city2)
         (= (timeTerre city4 city3) 10)
         (route city4 city3)
         
; plane init
         (at plane1 city0)
         (libre plane1)
         
; person init
         (at person1 city0)
         (at person2 city0)
         (at person3 city0)
         (at person4 city0)
         (at person5 city0)
         (at person6 city0)
         (at person7 city0)
         (at person8 city0)
         (at person9 city0)
         (at person10 city0)
         (at person11 city0)
         (at person12 city0)
         
)
(:goal (and 
         (at person1 city5)
         (at person2 city5)
         (at person3 city5)
         (at person4 city5)
         (at person5 city5)
         (at person6 city5)
         (at person7 city5)
         (at person8 city5)
         (at person9 city5)
         (at person10 city5)
         (at person11 city5)
         (at person12 city5)
         (at plane1 city5)
         ))
  (:metric (and (minimize (total-time)) (minimize (total-cost)))))

; Durations (C_I side) : 
; 20 11 15 18 
; Durations (C_G side) : 
; 10 24 16 13 
; Costs : 
; 778 289 476 334 
; Central flights : 
; 0 14 6 7 
; 14 0 8 16 
; 6 8 0 10 
; 7 16 10 0 